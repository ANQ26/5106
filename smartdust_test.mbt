test "test_calculate_mean" {
  let data = [1.0, 2.0, 3.0, 4.0, 5.0]
  let mean = calculate_mean(data)
  inspect(mean, content="3.0")
}

test "test_calculate_std_dev" {
  let data = [1.0, 2.0, 3.0, 4.0, 5.0]
  let std_dev = calculate_std_dev(data)
  let expected = @math.sqrt(2.0)
  let diff = @math.abs(std_dev - expected)
  inspect(diff < 0.001, content="true")
}

test "test_find_min_max" {
  let data = [3.0, 1.0, 4.0, 1.0, 5.0, 9.0]
  let min_val = find_min(data)
  let max_val = find_max(data)
  inspect(min_val, content="1.0")
  inspect(max_val, content="9.0")
}

test "test_zscore_anomaly_detection" {
  let mut detector = create_anomaly_detector(ZScore, 3.0, 100)
  
  let normal_data = [50.0, 51.0, 49.0, 50.5, 49.5, 50.2, 49.8, 50.1, 49.9, 50.0]
  detector = train_detector(detector, normal_data)
  
  let normal_result = detect_anomaly(detector, 50.0, 1000L)
  inspect(normal_result.is_anomaly, content="false")
  
  let anomaly_result = detect_anomaly(detector, 100.0, 2000L)
  inspect(anomaly_result.is_anomaly, content="true")
}

test "test_iqr_anomaly_detection" {
  let mut detector = create_anomaly_detector(IQR, 1.5, 100)
  
  let normal_data = [1.0, 2.0, 2.0, 3.0, 3.0, 3.0, 4.0, 4.0, 5.0]
  detector = train_detector(detector, normal_data)
  
  let normal_result = detect_anomaly(detector, 3.0, 1000L)
  inspect(normal_result.is_anomaly, content="false")
  
  let low_anomaly = detect_anomaly(detector, -5.0, 2000L)
  inspect(low_anomaly.is_anomaly, content="true")
  
  let high_anomaly = detect_anomaly(detector, 20.0, 3000L)
  inspect(high_anomaly.is_anomaly, content="true")
}

test "test_ewma_state" {
  let mut state = create_ewma_state(0.3, 0.3)
  
  inspect(state.is_initialized, content="false")
  
  state = update_ewma(state, 10.0)
  inspect(state.is_initialized, content="true")
  inspect(state.current_ewma, content="10.0")
  
  state = update_ewma(state, 20.0)
  let expected_ewma = 0.3 * 20.0 + 0.7 * 10.0
  let diff = @math.abs(state.current_ewma - expected_ewma)
  inspect(diff < 0.001, content="true")
}

test "test_task_creation" {
  let params: HashMap<String, String> = @hashmap.new()
  params.insert("key", "value")
  
  let resources = create_light_task_resource()
  let deps: Array<TaskDependency> = []
  
  let task = create_task(DataCollection, Normal, params, 1000L, None, resources, deps, 3)
  
  inspect(task.task_type == DataCollection, content="true")
  inspect(task.status == Pending, content="true")
}

test "test_scheduler_registration" {
  let mut scheduler = create_task_scheduler(LeastLoaded, 0.8)
  
  let capability = create_node_capability(
    "node_1",
    1.0,
    4,
    512.0,
    1024.0,
    100.0,
    [DataCollection, DataProcessing]
  )
  
  scheduler = register_node(scheduler, capability)
  
  let node_ids = scheduler.node_capabilities.keys()
  inspect(node_ids.length(), content="1")
  inspect(node_ids[0], content="node_1")
}

test "test_feature_extraction" {
  let extractor = create_feature_extractor(10, 0.5)
  
  let readings: Array<SensorReading> = []
  for i = 0; i < 10; i = i + 1 {
    let reading: SensorReading = {
      timestamp: Int64::from(i * 1000),
      sensor_id: "sensor_1",
      sensor_type: Temperature,
      value: 25.0 + i.to_double(),
      raw_value: None,
      quality: 0.95,
    }
    readings.push(reading)
  }
  
  let features = extract_features(extractor, readings)
  
  inspect(features.length() > 0, content="true")
}

test "test_data_normalizer" {
  let mut normalizer = create_data_normalizer(MinMax)
  
  let data = [10.0, 20.0, 30.0, 40.0, 50.0]
  normalizer = fit_normalizer(normalizer, data)
  
  inspect(normalizer.is_fitted, content="true")
  inspect(normalizer.min_val, content="10.0")
  inspect(normalizer.max_val, content="50.0")
  
  let normalized = normalize_value(normalizer, 30.0)
  inspect(normalized, content="0.5")
  
  let denormalized = denormalize_value(normalizer, 0.5)
  inspect(denormalized, content="30.0")
}

test "test_message_queue_fifo" {
  let mut queue = create_message_queue(10, FIFO)
  
  let msg1: NetworkMessage = {
    message_id: "msg1",
    source_node: "node1",
    target_node: "node2",
    message_type: DataRequest,
    timestamp: 1000L,
    payload: "data",
    ttl: 5,
  }
  
  let msg2: NetworkMessage = {
    message_id: "msg2",
    source_node: "node1",
    target_node: "node3",
    message_type: Heartbeat,
    timestamp: 2000L,
    payload: "",
    ttl: 3,
  }
  
  queue = enqueue_message(queue, msg1)
  queue = enqueue_message(queue, msg2)
  
  inspect(queue_size(queue), content="2")
  
  let (new_queue, dequeued) = dequeue_message(queue)
  inspect(dequeued != None, content="true")
  
  match dequeued {
    None => (),
    Some(msg) => inspect(msg.message_id, content="msg1")
  }
}

test "test_node_communication" {
  let node1 = create_network_node("node1", (0.0, 0.0), 100.0, 50)
  let node2 = create_network_node("node2", (50.0, 0.0), 100.0, 50)
  let node3 = create_network_node("node3", (200.0, 0.0), 100.0, 50)
  
  inspect(can_communicate(node1, node2), content="true")
  inspect(can_communicate(node1, node3), content="false")
}

test "test_decision_tree_creation" {
  let tree = create_decision_tree(3, 2)
  
  inspect(tree.max_depth, content="3")
  inspect(tree.min_samples_split, content="2")
  inspect(tree.root == None, content="true")
}

test "test_statistical_model" {
  let mut model = create_statistical_model()
  
  inspect(model.is_fitted, content="false")
  
  let data = [10.0, 12.0, 8.0, 11.0, 9.0, 10.5, 9.5]
  model = fit_statistical_model(model, data)
  
  inspect(model.is_fitted, content="true")
  
  let is_anomaly_normal = is_anomaly_statistical(model, 10.0, 3.0)
  inspect(is_anomaly_normal, content="false")
  
  let is_anomaly_high = is_anomaly_statistical(model, 100.0, 3.0)
  inspect(is_anomaly_high, content="true")
}

test "test_alert_severity_order" {
  inspect(Info < Warning, content="true")
  inspect(Warning < Critical, content="true")
  inspect(Critical < Emergency, content="true")
}

test "test_aggregate_anomaly_results" {
  let results: Array<AnomalyResult> = [
    {
      is_anomaly: true,
      anomaly_score: 3.5,
      severity: Warning,
      explanation: "test1",
      timestamp: 1000L,
    },
    {
      is_anomaly: true,
      anomaly_score: 5.0,
      severity: Critical,
      explanation: "test2",
      timestamp: 2000L,
    },
    {
      is_anomaly: false,
      anomaly_score: 1.0,
      severity: Info,
      explanation: "normal",
      timestamp: 3000L,
    },
  ]
  
  let (count, avg_score, max_severity) = aggregate_anomaly_results(results)
  
  inspect(count, content="2")
  let expected_avg = (3.5 + 5.0) / 2.0
  let diff = @math.abs(avg_score - expected_avg)
  inspect(diff < 0.001, content="true")
  inspect(max_severity == Critical, content="true")
}

test "test_scheduling_strategy_selection" {
  let mut scheduler = create_task_scheduler(BestFit, 0.8)
  
  let cap1 = create_node_capability("node_high", 1.0, 4, 512.0, 1024.0, 100.0, [DataCollection])
  let cap2 = create_node_capability("node_low", 0.5, 2, 256.0, 512.0, 50.0, [DataCollection])
  
  scheduler = register_node(scheduler, cap1)
  scheduler = register_node(scheduler, cap2)
  
  let available = get_available_nodes(scheduler, DataCollection)
  inspect(available.length(), content="2")
}
