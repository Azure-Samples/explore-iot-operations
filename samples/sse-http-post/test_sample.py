"""Check the Python embedded in the component manifests without deploying AIO."""

import hashlib
import json
import threading
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path
from types import ModuleType, SimpleNamespace

import pytest
import yaml

FIELD_IDS = [f"sample-field-{index:04d}" for index in range(210)]


@pytest.fixture
def embedded(monkeypatch):
    monkeypatch.setenv("SOURCE_TOPIC", "samples/sse-http-post/requests")
    monkeypatch.setenv("ACTION_TOPIC", "samples/sse-http-post/actions/post")
    monkeypatch.setenv("RESPONSE_TOPIC", "samples/sse-http-post/responses")
    modules = {}
    for manifest in ("time-sse.yaml", "http-post-relay.yaml"):
        resources = yaml.safe_load_all(Path(__file__).with_name(manifest).read_text())
        config = next(resource for resource in resources if resource["kind"] == "ConfigMap")
        for name, source in config["data"].items():
            module = ModuleType(name.removesuffix(".py"))
            exec(compile(source, name, "exec"), module.__dict__)
            modules[name] = module
    return modules


@pytest.fixture
def endpoint(embedded):
    server = ThreadingHTTPServer(("127.0.0.1", 0), embedded["clock.py"].ClockHandler)
    worker = threading.Thread(target=server.serve_forever, daemon=True)
    worker.start()
    yield f"http://127.0.0.1:{server.server_port}"
    server.shutdown()
    server.server_close()
    worker.join(timeout=5)


def test_given_json_when_posted_then_echo_preserves_body_and_hash(endpoint):
    body = json.dumps({"epoch_ms": 123000, "field_ids": FIELD_IDS}).encode()
    request = urllib.request.Request(
        f"{endpoint}/echo", body, {"Content-Type": "application/json"}
    )

    with urllib.request.urlopen(request, timeout=5) as response:
        result = json.load(response)

    assert result == {
        "method": "POST",
        "body": json.loads(body),
        "sha256": hashlib.sha256(body).hexdigest(),
        "content_type": "application/json",
    }


def test_given_invalid_json_when_posted_then_request_is_rejected(endpoint):
    request = urllib.request.Request(f"{endpoint}/echo", b"not-json")

    with pytest.raises(urllib.error.HTTPError) as error:
        urllib.request.urlopen(request, timeout=5)

    assert error.value.code == 400


def test_given_sse_subscription_when_connected_then_named_tick_is_emitted(endpoint):
    with urllib.request.urlopen(f"{endpoint}/events", timeout=5) as response:
        event = response.readline()
        data = response.readline()

    assert event == b"event: tick\n"
    assert isinstance(json.loads(data.decode().removeprefix("data: "))["epoch_ms"], int)


def test_given_busy_relay_when_message_received_then_no_second_invocation(embedded):
    state = embedded["relay.py"].RelayState()

    correlation = state.accept(1.0)
    busy = state.accept(1.1)

    assert len(correlation) == 16
    assert busy is None


def test_given_unknown_or_missing_reply_when_expired_then_relay_stays_paused(embedded):
    state = embedded["relay.py"].RelayState()
    state.accept(1.0)

    assert not state.complete(b"unrelated")
    assert state.expire(67.0)
    assert state.paused


def test_given_invocation_when_properties_built_then_native_mqtt_fields_are_set(embedded):
    properties = embedded["relay.py"].invocation_properties(b"1234567890123456")

    assert properties.ResponseTopic == "samples/sse-http-post/responses"
    assert properties.CorrelationData == b"1234567890123456"
    assert properties.MessageExpiryInterval == 60
    assert properties.ContentType == "application/json"


def test_given_success_status_but_wrong_echo_when_validated_then_it_fails(embedded):
    properties = SimpleNamespace(UserProperty=[("__stat", "200")])

    with pytest.raises(ValueError, match="original POST body"):
        embedded["relay.py"].validate_echo(
            b'{"method":"POST","body":{}}', properties, b'{"different":true}'
        )
