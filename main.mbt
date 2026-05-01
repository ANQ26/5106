pub struct SmartDustNode {
  node_id: String
  location: (Double, Double)
  sensors: HashMap<String, SensorMetadata>
  data_collector: DataCollector
  anomaly_detector: AnomalyDetector
  inference_engine: LightweightInferenceEngine
  task_scheduler: TaskScheduler
  network_node: NetworkNode
  alerts: Array<Alert>
  running: Bool
}

pub struct SimulationConfig {
  num_nodes: Int
  simulation_duration: Int
  sampling_interval_ms: Int
  anomaly_probability: Double
  network_latency_ms: Int
  packet_loss_rate: Double
}

pub struct SimulationStats {
  total_readings: Int
  anomalies_detected: Int
  alerts_generated: Int
  messages_sent: Int
  tasks_completed: Int
  avg_latency_ms: Double
  start_time: Int64
  end_time: Option<Int64>
}

pub fn create_simulation_config() -> SimulationConfig {
  {
    num_nodes: 5,
    simulation_duration: 100,
    sampling_interval_ms: 1000,
    anomaly_probability: 0.05,
    network_latency_ms: 50,
    packet_loss_rate: 0.01,
  }
}

pub fn create_simulation_stats(start_time: Int64) -> SimulationStats {
  {
    total_readings: 0,
    anomalies_detected: 0,
    alerts_generated: 0,
    messages_sent: 0,
    tasks_completed: 0,
    avg_latency_ms: 0.0,
    start_time: start_time,
    end_time: None,
  }
}

pub fn create_smart_dust_node(
  node_id: String,
  location: (Double, Double),
  radio_range: Double
) -> SmartDustNode {
  let mut sensors: HashMap<String, SensorMetadata> = @hashmap.new()
  
  let mic_sensor: SensorMetadata = {
    id: node_id + "_mic",
    sensor_type: Microphone,
    location: location,
    sampling_rate: 44100,
    accuracy: 0.95,
    power_consumption: 0.1,
    is_active: true,
  }
  
  let temp_sensor: SensorMetadata = {
    id: node_id + "_temp",
    sensor_type: Temperature,
    location: location,
    sampling_rate: 1,
    accuracy: 0.98,
    power_consumption: 0.01,
    is_active: true,
  }
  
  let vib_sensor: SensorMetadata = {
    id: node_id + "_vib",
    sensor_type: Vibration,
    location: location,
    sampling_rate: 100,
    accuracy: 0.90,
    power_consumption: 0.05,
    is_active: true,
  }
  
  sensors.insert(mic_sensor.id, mic_sensor)
  sensors.insert(temp_sensor.id, temp_sensor)
  sensors.insert(vib_sensor.id, vib_sensor)
  
  let collector = create_data_collector(1000, 100)
  let detector = create_anomaly_detector(Hybrid, 3.0, 100)
  let engine = create_lightweight_engine(Hybrid)
  
  let mut scheduler = create_task_scheduler(LeastLoaded, 0.8)
  let node_cap = create_node_capability(
    node_id,
    1.0,
    4,
    512.0,
    1024.0,
    100.0,
    [DataCollection, DataProcessing, AnomalyDetection, ModelInference]
  )
  scheduler = register_node(scheduler, node_cap)
  
  let network_node = create_network_node(node_id, location, radio_range, 50)
  
  {
    node_id: node_id,
    location: location,
    sensors: sensors,
    data_collector: collector,
    anomaly_detector: detector,
    inference_engine: engine,
    task_scheduler: scheduler,
    network_node: network_node,
    alerts: [],
    running: true,
  }
}

pub fn generate_sensor_reading(
  node_id: String,
  sensor_type: SensorType,
  timestamp: Int64,
  is_anomaly: Bool
) -> SensorReading {
  let base_value = match sensor_type {
    Microphone => 65.0 + @random.double() * 20.0,
    Temperature => 25.0 + @random.double() * 10.0,
    Humidity => 50.0 + @random.double() * 30.0,
    Pressure => 1013.0 + @random.double() * 20.0,
    Vibration => 0.1 + @random.double() * 0.5,
    Light => 500.0 + @random.double() * 1000.0,
    Custom(_) => 50.0 + @random.double() * 50.0,
  }
  
  let value = if is_anomaly {
    let anomaly_factor = 3.0 + @random.double() * 5.0
    base_value * anomaly_factor
  } else {
    base_value
  }
  
  let sensor_id = match sensor_type {
    Microphone => node_id + "_mic",
    Temperature => node_id + "_temp",
    Humidity => node_id + "_hum",
    Pressure => node_id + "_press",
    Vibration => node_id + "_vib",
    Light => node_id + "_light",
    Custom(name) => node_id + "_" + name,
  }
  
  {
    timestamp: timestamp,
    sensor_id: sensor_id,
    sensor_type: sensor_type,
    value: value,
    raw_value: None,
    quality: if is_anomaly { 0.3 } else { 0.95 },
  }
}

pub fn process_reading(
  mut node: SmartDustNode,
  reading: SensorReading,
  timestamp: Int64
) -> SmartDustNode {
  node.data_collector = collect_reading(node.data_collector, reading)
  
  node.anomaly_detector = update_detector_history(node.anomaly_detector, reading.value)
  
  let result = detect_anomaly(node.anomaly_detector, reading.value, timestamp)
  
  if result.is_anomaly {
    let alert: Alert = {
      alert_id: "alert_" + timestamp.to_string(),
      severity: result.severity,
      timestamp: timestamp,
      source_sensor: reading.sensor_id,
      description: result.explanation + " - Value: " + reading.value.to_string(),
      raw_data: Some(reading),
    }
    node.alerts.push(alert)
  }
  
  node
}

pub fn collect_all_sensors(
  mut node: SmartDustNode,
  timestamp: Int64,
  anomaly_prob: Double
) -> SmartDustNode {
  let sensor_types = [Microphone, Temperature, Vibration]
  
  for sensor_type in sensor_types {
    let is_anomaly = @random.double() < anomaly_prob
    let reading = generate_sensor_reading(node.node_id, sensor_type, timestamp, is_anomaly)
    node = process_reading(node, reading, timestamp)
  }
  
  node
}

pub fn create_alert_task(alert: Alert, timestamp: Int64) -> Task {
  let mut params: HashMap<String, String> = @hashmap.new()
  params.insert("alert_id", alert.alert_id)
  params.insert("severity", match alert.severity {
    Info => "Info",
    Warning => "Warning",
    Critical => "Critical",
    Emergency => "Emergency",
  })
  params.insert("description", alert.description)
  
  let priority = match alert.severity {
    Emergency => RealTime,
    Critical => Highest,
    Warning => High,
    Info => Normal,
  }
  
  let resources = create_medium_task_resource()
  let deps: Array<TaskDependency> = []
  
  create_task(Communication, priority, params, timestamp, None, resources, deps, 3)
}

pub fn create_data_collection_task(node_id: String, timestamp: Int64) -> Task {
  let mut params: HashMap<String, String> = @hashmap.new()
  params.insert("node_id", node_id)
  params.insert("action", "collect")
  
  let resources = create_light_task_resource()
  let deps: Array<TaskDependency> = []
  
  create_task(DataCollection, Normal, params, timestamp, None, resources, deps, 3)
}

pub fn create_analysis_task(timestamp: Int64) -> Task {
  let mut params: HashMap<String, String> = @hashmap.new()
  params.insert("analysis_type", "anomaly")
  
  let resources = create_medium_task_resource()
  let deps: Array<TaskDependency> = []
  
  create_task(DataProcessing, High, params, timestamp, None, resources, deps, 3)
}

pub fn run_simulation_step(
  mut node: SmartDustNode,
  timestamp: Int64,
  config: SimulationConfig,
  mut stats: SimulationStats
) -> (SmartDustNode, SimulationStats) {
  node = collect_all_sensors(node, timestamp, config.anomaly_probability)
  
  stats.total_readings = stats.total_readings + 3
  
  let mut alert_count = 0
  for alert in node.alerts {
    alert_count = alert_count + 1
  }
  stats.anomalies_detected = alert_count
  
  let (mut scheduler, results) = schedule_pending_tasks(node.task_scheduler, timestamp)
  node.task_scheduler = scheduler
  
  for result in results {
    if result.status == Assigned {
      stats.tasks_completed = stats.tasks_completed + 1
    }
  }
  
  (node, stats)
}

pub fn print_node_status(node: SmartDustNode) {
  println("=== Node " + node.node_id + " Status ===")
  println("Location: (" + node.location.0.to_string() + ", " + node.location.1.to_string() + ")")
  
  let readings = node.data_collector.data_buffer.length()
  println("Data buffer: " + readings.to_string() + " readings")
  
  let anomalies = node.alerts.length()
  println("Alerts: " + anomalies.to_string())
  
  let (load, pending, running, completed) = get_system_load(node.task_scheduler)
  println("System load: " + load.to_string())
  println("Tasks - Pending: " + pending.to_string() + ", Running: " + running.to_string() + ", Completed: " + completed.to_string())
  
  println("")
}

pub fn print_simulation_stats(stats: SimulationStats) {
  println("=== Simulation Statistics ===")
  println("Total readings: " + stats.total_readings.to_string())
  println("Anomalies detected: " + stats.anomalies_detected.to_string())
  println("Alerts generated: " + stats.alerts_generated.to_string())
  println("Messages sent: " + stats.messages_sent.to_string())
  println("Tasks completed: " + stats.tasks_completed.to_string())
  
  match stats.end_time {
    None => (),
    Some(end_time) => {
      let duration = end_time - stats.start_time
      println("Simulation duration: " + duration.to_string() + " ms")
    }
  }
  
  println("")
}

pub fn generate_node_positions(num_nodes: Int) -> Array<(Double, Double)> {
  let mut positions: Array<(Double, Double)> = []
  
  for i = 0; i < num_nodes; i = i + 1 {
    let x = (@random.double() * 100.0) - 50.0
    let y = (@random.double() * 100.0) - 50.0
    positions.push((x, y))
  }
  
  positions
}

pub fn create_network_of_nodes(num_nodes: Int, radio_range: Double) -> Array<SmartDustNode> {
  let positions = generate_node_positions(num_nodes)
  let mut nodes: Array<SmartDustNode> = []
  
  for i = 0; i < num_nodes; i = i + 1 {
    let node_id = "node_" + i.to_string()
    let position = positions[i]
    let node = create_smart_dust_node(node_id, position, radio_range)
    nodes.push(node)
  }
  
  nodes
}

pub fn setup_network_simulator(nodes: Array<SmartDustNode>, config: SimulationConfig) -> NetworkSimulator {
  let mut simulator = create_network_simulator(config.network_latency_ms, config.packet_loss_rate)
  
  for node in nodes {
    simulator = add_node(simulator, node.network_node)
  }
  
  simulator = discover_neighbors(simulator)
  
  simulator
}

pub fn train_detector_with_normal_data(
  mut detector: AnomalyDetector,
  num_samples: Int
) -> AnomalyDetector {
  let mut normal_data: Array<Double> = []
  
  for _ = 0; _ < num_samples; _ = _ + 1 {
    let normal_value = 50.0 + @random.double() * 20.0
    normal_data.push(normal_value)
  }
  
  train_detector(detector, normal_data)
}

pub fn initialize_inference_engine(engine: LightweightInferenceEngine) -> LightweightInferenceEngine {
  let mut features: Array<Array<Double>> = []
  let mut labels: Array<Double> = []
  
  for i = 0; i < 20; i = i + 1 {
    let is_anomaly = i % 2 == 0
    let base_val = if is_anomaly { 100.0 } else { 50.0 }
    let feature = [
      base_val + @random.double() * 10.0,
      @random.double() * 5.0,
      @random.double() * 3.0,
    ]
    features.push(feature)
    labels.push(if is_anomaly { 1.0 } else { 0.0 })
  }
  
  let mut tree = create_decision_tree(3, 2)
  tree = train_simple_decision_tree(tree, features, labels)
  
  {
    engine with 
      decision_tree: Some(tree),
      statistical_model: {
        mean: 50.0,
        std_dev: 10.0,
        min_val: 40.0,
        max_val: 60.0,
        is_fitted: true,
      }
  }
}

pub fn run_full_simulation(config: SimulationConfig) -> SimulationStats {
  println("=== Starting Smart Dust Simulation ===")
  println("Configuration:")
  println("  Number of nodes: " + config.num_nodes.to_string())
  println("  Duration: " + config.simulation_duration.to_string() + " steps")
  println("  Sampling interval: " + config.sampling_interval_ms.to_string() + " ms")
  println("  Anomaly probability: " + config.anomaly_probability.to_string())
  println("")
  
  let start_time = Int64::from(0)
  let mut stats = create_simulation_stats(start_time)
  
  let nodes = create_network_of_nodes(config.num_nodes, 50.0)
  
  let mut initialized_nodes: Array<SmartDustNode> = []
  for node in nodes {
    let trained_detector = train_detector_with_normal_data(node.anomaly_detector, 50)
    let initialized_engine = initialize_inference_engine(node.inference_engine)
    
    let updated_node = {
      node with 
        anomaly_detector: trained_detector,
        inference_engine: initialized_engine
    }
    initialized_nodes.push(updated_node)
  }
  
  let simulator = setup_network_simulator(initialized_nodes, config)
  
  println("Network initialized with " + initialized_nodes.length().to_string() + " nodes")
  println("")
  
  let mut current_step = 0
  while current_step < config.simulation_duration {
    let timestamp = Int64::from(current_step * config.sampling_interval_ms)
    
    if current_step % 10 == 0 {
      println("Step " + current_step.to_string() + " / " + config.simulation_duration.to_string())
    }
    
    let mut updated_nodes: Array<SmartDustNode> = []
    for node in initialized_nodes {
      let (updated_node, updated_stats) = run_simulation_step(node, timestamp, config, stats)
      stats = updated_stats
      updated_nodes.push(updated_node)
    }
    initialized_nodes = updated_nodes
    
    if current_step % 20 == 0 && current_step > 0 {
      for node in initialized_nodes {
        let data_task = create_data_collection_task(node.node_id, timestamp)
        let (scheduler, _) = submit_task(node.task_scheduler, data_task)
        node.task_scheduler = scheduler
      }
    }
    
    current_step = current_step + 1
  }
  
  let end_time = Int64::from(current_step * config.sampling_interval_ms)
  stats.end_time = Some(end_time)
  
  println("")
  println("=== Final Node Statuses ===")
  for node in initialized_nodes {
    print_node_status(node)
  }
  
  println("")
  print_simulation_stats(stats)
  
  stats
}

pub fn demo_basic_usage() {
  println("=== Smart Dust System - Basic Usage Demo ===")
  println("")
  
  let config = {
    num_nodes: 3,
    simulation_duration: 50,
    sampling_interval_ms: 1000,
    anomaly_probability: 0.1,
    network_latency_ms: 100,
    packet_loss_rate: 0.01,
  }
  
  let stats = run_full_simulation(config)
  
  println("")
  println("=== Demo Complete ===")
}

pub fn main {
  println("")
  println("================================================")
  println("  Smart Dust - 智能微尘协同感知系统")
  println("  Powered by MoonBit")
  println("================================================")
  println("")
  
  println("系统功能模块:")
  println("  1. 轻量级AI推理引擎 (决策树 + 规则引擎 + 统计模型)")
  println("  2. 数据采集与预处理 (实时清洗、特征提取)")
  println("  3. 异常检测算法 (7种检测方法)")
  println("  4. 节点间通信协议 (广播、路由、消息队列)")
  println("  5. 协同任务调度器 (6种调度策略)")
  println("")
  
  println("开始运行模拟演示...")
  println("")
  
  demo_basic_usage()
  
  println("")
  println("================================================")
  println("  系统演示完成")
  println("================================================")
  println("")
}
