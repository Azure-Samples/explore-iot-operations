# Rust WASM Operators

This directory contains WebAssembly (WASM) operator projects implemented in Rust. Each operator demonstrates best practices for different operator types and data processing patterns and is wired for the VS Code extension layout (operators live beside the graph YAML files).

## Quick Start

To build any operator in this folder:

```bash
# Navigate to an operator directory
cd temperature/

# Build with the streamlined Docker builder
docker run --rm -v "$(pwd):/workspace" ghcr.io/azure-samples/explore-iot-operations/rust-wasm-builder --app-name temperature

# Output will be in: bin/x86_64/release/temperature.wasm
```

## Operator Categories

### Data Processing Operators

#### collection - Data Aggregation
- Path: `collection/`
- Operator Type: Accumulate
- Purpose: Aggregate sensor data from multiple sources (temperature, humidity, object detection)
- Use Cases: 
  - Multi-sensor data fusion
  - Creating composite sensor readings
  - Building data summaries for analytics
- Key Features: Handles different data types, configurable time windows

#### enrichment - Data Enhancement  
- Path: `enrichment/`
- Operator Type: Map
- Purpose: Enhance temperature data with threshold flags and metadata
- Use Cases:
  - Adding computed fields to existing data
  - Flagging out-of-range values
  - Data quality indicators
- Key Features: Configuration-driven thresholds, preserves original data

#### format - Data Transformation
- Path: `format/`
- Operator Type: Map  
- Purpose: Decode and rescale snapshot images for object detection processing
- Use Cases:
  - Image preprocessing pipelines
  - Format conversion between systems
  - Data normalization
- Key Features: Image processing, memory-efficient transformations

#### opc-ua - Data Transformation
 - Path: `opc-ua/`
 - Operator Type: Map
 - Purpose: "Flatten" OPC UA DataType to produce database-friendly payloads.
 - Use Case: Convert OPC UA-formatted telemetry—typically represented as nested structures such as
"TagName": { "Value": X, "SourceTimeStamp": Y }—into a flat, database-friendly format where each tag becomes an individual row with the fields tagName, value, and timestamp.

### Sensor-Specific Processors

#### temperature - Temperature Processing Suite
- Path: `temperature/`
- Multiple Operators: Map, Branch, Filter, Accumulate
- Purpose: Comprehensive temperature data processing
- Operators:
  - Map: Convert Fahrenheit ↔ Celsius with configurable precision
  - Branch: Route data based on sensor type (temperature vs humidity)  
  - Filter: Remove readings outside configurable thresholds
  - Accumulate: Time-windowed aggregation with statistical summaries
- Use Cases: HVAC systems, environmental monitoring, industrial processes

#### humidity - Humidity Data Processing
- Path: `humidity/`
- Operator Type: Accumulate
- Purpose: Process and aggregate humidity sensor readings
- Use Cases:
  - Environmental monitoring
  - Climate control systems
  - Data quality assurance
- Key Features: Configurable time windows, statistical aggregation

#### snapshot - Image/Video Processing
- Path: `snapshot/`
- Multiple Operators: Branch, Map, Accumulate
- Purpose: Process visual data for object detection workflows
- Operators:
  - Branch: Route visual vs non-visual data streams
  - Map: Extract highest-confidence object detection results
  - Accumulate: Batch process multiple frames within time windows
- Use Cases: Computer vision pipelines, surveillance systems, quality control

### Timing and Flow Control

#### window - Time-Based Processing
- Path: `window/`
- Operator Type: Delay
- Purpose: Control data timing and implement windowing strategies
- Use Cases:
  - Real-time data buffering
  - Event ordering and synchronization
  - Time-based data processing
- Key Features: Configurable delay intervals, preserves data ordering

### Azure AI Video Indexer insights processing

#### viconverter - insights conversion processing
- Path: `viconverter/`
- Operator Type: Map
- Purpose: transform and flatten video indexer insights to specific format that can be further processed and stored by Azure Event Hub and Fabric Lakehouse.
- Use Cases:
  - Computer vision pipelines
  - Image processing
  - surveillance systems

### Media connector and inference connector processing

These operators implement the capture, pre-processing, and post-processing transforms of a pipeline that runs inference on camera images that the media connector captures when an event happens. Each operator's `rust-toolchain.toml` selects Rust 1.90. `media-capture` and `select-snapshot` use the stable `azure_iot_operations_wasm_graph` crate from crates.io. `yolov8-detections` uses the preview crate and requires a host with File Store support.

#### media-capture - Media connector ExtractClip call
- Path: `media-capture/`
- Operator Type: Map
- Purpose: For each message, call the `ExtractClip` management action of a media connector asset through the command invoker, for the snapshots stored in the second before the message timestamp, and output the response
- Graph definition: `graph-media-capture.yaml`, with the required `action_topic` and `stream_configuration_name` parameters

#### select-snapshot - Snapshot selection
- Path: `select-snapshot/`
- Operator Type: Map
- Purpose: Select the copied snapshot nearest to the event time from an `ExtractClip` response, and output its path relative to the media connector's `localSharedPath`
- Graph definition: `graph-select-snapshot.yaml`

#### yolov8-detections - YOLOv8 output conversion
- Path: `yolov8-detections/`
- Operator Type: Map
- Purpose: Read the YOLOv8 model output that the inference connector writes, from the `responses` file store, and convert it into labeled detections above a confidence threshold. Gets the labels with the inference connector's `getModelInfo` command
- Graph definition: `graph-yolov8-detections.yaml`, with the required `model_name` and `output_name` parameters, and the optional `confidence_threshold` parameter

## Architecture Patterns

### Operator Type Implementations

Each operator demonstrates different patterns:

- Map Operators: 1:1 data transformations with state preservation
- Filter Operators: Conditional data passing with configurable predicates  
- Branch Operators: Multi-path routing with dynamic decision logic
- Accumulate Operators: Time-windowed aggregation with configurable functions
- Delay Operators: Temporal control with ordering guarantees

### Configuration Patterns

Operators show various configuration approaches:

```rust
// Parameter-driven configuration
fn init(config: ModuleConfiguration) -> bool {
    let threshold = config.get_parameter("temperature_threshold")
        .and_then(|s| s.parse::<f64>().ok())
        .unwrap_or(25.0);
    // ...
}

// Feature flag configuration  
if config.has_feature("enable_celsius_conversion") {
    // Optional functionality
}

// Multi-parameter validation
let required_params = ["min_temp", "max_temp", "unit"];
for param in required_params {
    if !config.has_parameter(param) {
        return false; // Fail initialization
    }
}
```

## Usage in Data Flow Graphs

These operators can be referenced in graph YAML configurations:

```yaml
metadata:
  name: "Simple graph"
  description: "A graph that transforms temperature from Fahrenheit to Celsius"
  version: "1.0.0"
  $schema: "https://www.schemastore.org/aio-wasm-graph-config-1.0.0.json"
  vendor: "Microsoft"

moduleRequirements:
  apiVersion: "1.1.0"
  runtimeVersion: "1.1.0"

operations:
  - operationType: "map"
    name: "temp-converter"
    module: "temperature:1.0.0"  # References temperature example
    
  - operationType: "filter" 
    name: "temp-filter"
    module: "temperature:1.0.0"

moduleConfigurations:
  - name: temp-converter
    parameters:
      target_unit:
        name: celsius
        required: true
      precision:
        name: "2"
        required: false
```

## Development Guidelines

### Building Operators

Each operator includes:
- Cargo.toml: Dependency configuration with SDK version
- src/lib.rs: Operator implementation with proper error handling  
- README.md: Specific usage instructions and configuration options

### Testing Operators

```bash
# Build in debug mode for testing
docker run --rm -v "$(pwd):/workspace" ghcr.io/azure-samples/explore-iot-operations/rust-wasm-builder --app-name temperature --build-mode debug

# Validate WASM output
file bin/x86_64/release/temperature.wasm
# Should output: WebAssembly (wasm) binary module
```

### Performance Characteristics

| Example | Binary Size | Processing Latency | Memory Usage |
|---------|-------------|-------------------|--------------|
| temperature/map | ~1.6MB | <1ms | <10KB |  
| snapshot/map | ~2.1MB | 5-15ms | 50-200KB |
| collection/accumulate | ~1.8MB | 1-3ms | 20-100KB |
| format/map | ~2.3MB | 10-50ms | 100-500KB |

*Note: Measurements on typical x86_64 systems with release builds*

## Related Documentation

- [Main WASM Guide](../README.md): Complete development guide
- [Rust Development Patterns](../README.md#operator-development-patterns): Rust-specific patterns
- [Graph Configuration](../../README.md#graph-definition): Using operators in graphs
- [WIT Interfaces](../../README.md#data-model-and-wit-interfaces): Interface specifications
