pub enum SensorType {
  Microphone
  Temperature
  Humidity
  Pressure
  Vibration
  Light
  Custom(String)
} derive(Debug, Eq, Hash)

pub struct SensorReading {
  timestamp: Int64
  sensor_id: String
  sensor_type: SensorType
  value: Double
  raw_value: Option<Array<Double>>
  quality: Double
} derive(Debug)

pub struct SensorDataBatch {
  readings: Array<SensorReading>
  start_time: Int64
  end_time: Int64
  count: Int
} derive(Debug)

pub struct SensorMetadata {
  id: String
  sensor_type: SensorType
  location: (Double, Double)
  sampling_rate: Int
  accuracy: Double
  power_consumption: Double
  is_active: Bool
} derive(Debug)

pub struct NodeStatus {
  node_id: String
  is_connected: Bool
  battery_level: Double
  cpu_usage: Double
  memory_usage: Double
  last_heartbeat: Int64
} derive(Debug)

pub enum MessageType {
  DataRequest
  DataResponse
  StatusUpdate
  TaskAssignment
  TaskResult
  Heartbeat
  Alert
} derive(Debug, Eq, Hash)

pub struct NetworkMessage {
  message_id: String
  source_node: String
  target_node: String
  message_type: MessageType
  timestamp: Int64
  payload: String
  ttl: Int
} derive(Debug)

pub struct Alert {
  alert_id: String
  severity: AlertSeverity
  timestamp: Int64
  source_sensor: String
  description: String
  raw_data: Option<SensorReading>
} derive(Debug)

pub enum AlertSeverity {
  Info
  Warning
  Critical
  Emergency
} derive(Debug, Eq, Hash, Ord)

pub struct Task {
  task_id: String
  task_type: TaskType
  priority: Int
  status: TaskStatus
  assigned_node: Option<String>
  parameters: HashMap[String, String]
  created_at: Int64
  deadline: Option<Int64>
} derive(Debug)

pub enum TaskType {
  DataCollection
  DataProcessing
  AnomalyDetection
  ModelInference
  Communication
  SystemMaintenance
} derive(Debug, Eq, Hash)

pub enum TaskStatus {
  Pending
  Running
  Completed
  Failed
  Cancelled
} derive(Debug, Eq, Hash)
