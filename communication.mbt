pub struct MessageQueue {
  queue: Array<NetworkMessage>
  max_size: Int
  priority_strategy: PriorityStrategy
}

pub enum PriorityStrategy {
  FIFO
  PriorityBased
  DeadlineBased
}

pub struct NetworkNode {
  node_id: String
  position: (Double, Double)
  radio_range: Double
  is_available: Bool
  message_queue: MessageQueue
  received_messages: Array<NetworkMessage>
  neighbors: Array<String>
}

pub struct NetworkSimulator {
  nodes: HashMap<String, NetworkNode>
  message_log: Array<NetworkMessage>
  network_latency: Int
  packet_loss_rate: Double
}

pub struct RoutingTable {
  routes: HashMap<String, Array<String>>
  distances: HashMap<String, Int>
  updated_at: Int64
}

pub struct MessageRouter {
  routing_table: RoutingTable
  broadcast_threshold: Int
  max_hops: Int
}

pub fn create_message_queue(max_size: Int, strategy: PriorityStrategy) -> MessageQueue {
  {
    queue: [],
    max_size: max_size,
    priority_strategy: strategy,
  }
}

pub fn enqueue_message(mut queue: MessageQueue, message: NetworkMessage) -> (MessageQueue {
  if queue.queue.length() >= queue.max_size {
    queue.queue.remove_at(0)
  }
  queue.queue.push(message)
  queue
}

pub fn dequeue_message(mut queue: MessageQueue) -> (MessageQueue, Option<NetworkMessage>) {
  if queue.queue.length() == 0 {
    (queue, None)
  } else {
    match queue.priority_strategy {
      FIFO => {
        let msg = queue.queue.remove_at(0)
        (queue, Some(msg))
      },
      PriorityBased => {
        let (index, _) = find_highest_priority(queue.queue)
        if index >= 0 {
          let msg = queue.queue.remove_at(index)
          (queue, Some(msg))
        } else {
          (queue, None)
        }
      },
      DeadlineBased => {
        let (index, _) = find_earliest_deadline(queue.queue)
        if index >= 0 {
          let msg = queue.queue.remove_at(index)
          (queue, Some(msg))
        } else {
          (queue, None)
        }
      }
    }
  }
}

fn find_highest_priority(messages: Array<NetworkMessage>) -> (Int, NetworkMessage) {
  if messages.length() == 0 {
    return (-1, {
      message_id: "",
      source_node: "",
      target_node: "",
      message_type: Heartbeat,
      timestamp: 0L,
      payload: "",
      ttl: 0,
    })
  }
  
  let mut best_index = 0
  let mut best_msg = messages[0]
  let mut best_priority = get_message_priority(best_msg.message_type)
  
  for i = 1; i < messages.length(); i = i + 1 {
    let msg = messages[i]
    let priority = get_message_priority(msg.message_type)
    if priority > best_priority {
      best_priority = priority
      best_index = i
      best_msg = msg
    }
  }
  
  (best_index, best_msg)
}

fn get_message_priority(msg_type: MessageType) -> Int {
  match msg_type {
    Emergency => 10,
    Alert => 9,
    TaskResult => 7,
    DataResponse => 6,
    StatusUpdate => 5,
    Heartbeat => 4,
    TaskAssignment => 3,
    DataRequest => 2,
    _ => 1
  }
}

fn find_earliest_deadline(messages: Array<NetworkMessage>) -> (Int, NetworkMessage) {
  if messages.length() == 0 {
    return (-1, {
      message_id: "",
      source_node: "",
      target_node: "",
      message_type: Heartbeat,
      timestamp: 0L,
      payload: "",
      ttl: 0,
    })
  }
  
  let mut best_index = 0
  let mut best_msg = messages[0]
  let mut earliest_ts = best_msg.timestamp
  
  for i = 1; i < messages.length(); i = i + 1 {
    let msg = messages[i]
    if msg.timestamp < earliest_ts {
      earliest_ts = msg.timestamp
      best_index = i
      best_msg = msg
    }
  }
  
  (best_index, best_msg)
}

pub fn peek_message(queue: MessageQueue) -> Option<NetworkMessage> {
  if queue.queue.length() == 0 {
    None
  } else {
    Some(queue.queue[0])
  }
}

pub fn queue_size(queue: MessageQueue) -> Int {
  queue.queue.length()
}

pub fn create_network_node(node_id: String, position: (Double, Double), radio_range: Double, queue_size: Int) -> NetworkNode {
  {
    node_id: node_id,
    position: position,
    radio_range: radio_range,
    is_available: true,
    message_queue: create_message_queue(queue_size, FIFO),
    received_messages: [],
    neighbors: [],
  }
}

pub fn add_neighbor(mut node: NetworkNode, neighbor_id: String) -> NetworkNode {
  if not node.neighbors.contains(neighbor_id) {
    node.neighbors.push(neighbor_id)
  }
  node
}

pub fn can_communicate(node1: NetworkNode, node2: NetworkNode) -> Bool {
  let (x1, y1) = node1.position
  let (x2, y2) = node2.position
  
  let dx = x2 - x1
  let dy = y2 - y1
  let distance = @math.sqrt(dx * dx + dy * dy)
  
  distance <= node1.radio_range && distance <= node2.radio_range
}

pub fn send_message(mut node: NetworkNode, message: NetworkMessage) -> NetworkNode {
  node.message_queue = enqueue_message(node.message_queue, message)
  node
}

pub fn receive_message(mut node: NetworkNode, message: NetworkMessage) -> NetworkNode {
  if message.ttl > 0 {
    let updated_msg = {
      message with ttl: message.ttl - 1
    }
    node.received_messages.push(updated_msg)
  }
  node
}

pub fn create_network_simulator(latency: Int, packet_loss: Double) -> NetworkSimulator {
  {
    nodes: @hashmap.new(),
    message_log: [],
    network_latency: latency,
    packet_loss_rate: packet_loss,
  }
}

pub fn add_node(mut simulator: NetworkSimulator, node: NetworkNode) -> NetworkSimulator {
  simulator.nodes.insert(node.node_id, node)
  simulator
}

pub fn get_node(simulator: NetworkSimulator, node_id: String) -> Option<NetworkNode> {
  simulator.nodes.get(node_id)
}

pub fn discover_neighbors(mut simulator: NetworkSimulator) -> NetworkSimulator {
  let node_ids = simulator.nodes.keys()
  
  for i = 0; i < node_ids.length(); i = i + 1 {
    let id1 = node_ids[i]
    match simulator.nodes.get(id1) {
      None => (),
      Some(node1) => {
        let mut updated_node1 = node1
        for j = 0; j < node_ids.length(); j = j + 1 {
          if i != j {
            let id2 = node_ids[j]
            match simulator.nodes.get(id2) {
              None => (),
              Some(node2) => {
                if can_communicate(node1, node2) {
                  updated_node1 = add_neighbor(updated_node1, id2)
                }
              }
            }
          }
        }
        simulator.nodes.insert(id1, updated_node1)
      }
    }
  }
  
  simulator
}

pub fn broadcast_message(mut simulator: NetworkSimulator, source_id: String, message: NetworkMessage) -> NetworkSimulator {
  match simulator.nodes.get(source_id) {
    None => simulator,
    Some(source_node) => {
      for neighbor_id in source_node.neighbors {
        match simulator.nodes.get(neighbor_id) {
          None => (),
          Some(mut neighbor_node) => {
            if message.ttl > 0 {
              let new_message = {
                message with 
                  source_node: source_id,
                  target_node: neighbor_id,
                  ttl: message.ttl - 1
              }
              neighbor_node = receive_message(neighbor_node, new_message)
              simulator.nodes.insert(neighbor_id, neighbor_node)
              simulator.message_log.push(new_message)
            }
          }
        }
      }
      simulator
    }
  }
}

pub fn route_message(mut simulator: NetworkSimulator, message: NetworkMessage) -> (NetworkSimulator, Bool) {
  if message.ttl <= 0 {
    return (simulator, false)
  }
  
  match simulator.nodes.get(message.source_node) {
    None => (simulator, false),
    Some(source_node) => {
      match simulator.nodes.get(message.target_node) {
        None => (simulator, false),
        Some(target_node) => {
          if can_communicate(source_node, target_node) {
            let mut updated_target = target_node
            updated_target = receive_message(updated_target, message)
            simulator.nodes.insert(message.target_node, updated_target)
            simulator.message_log.push(message)
            (simulator, true)
          } else {
            let mut delivered = false
            for neighbor_id in source_node.neighbors {
              match simulator.nodes.get(neighbor_id) {
                None => (),
                Some(mut neighbor_node) => {
                  let forwarded_msg = {
                    message with 
                      source_node: message.source_node,
                      target_node: message.target_node,
                      ttl: message.ttl - 1
                  }
                  neighbor_node = receive_message(neighbor_node, forwarded_msg)
                  simulator.nodes.insert(neighbor_id, neighbor_node)
                  simulator.message_log.push(forwarded_msg)
                  delivered = true
                }
              }
            }
            (simulator, delivered)
          }
        }
      }
    }
  }
}

pub fn create_routing_table() -> RoutingTable {
  {
    routes: @hashmap.new(),
    distances: @hashmap.new(),
    updated_at: 0L,
  }
}

pub fn add_route(mut table: RoutingTable, target: String, path: Array<String>, distance: Int) -> RoutingTable {
  table.routes.insert(target, path)
  table.distances.insert(target, distance)
  table
}

pub fn get_route(table: RoutingTable, target: String) -> Option<Array<String>> {
  table.routes.get(target)
}

pub fn create_message_router(max_hops: Int) -> MessageRouter {
  {
    routing_table: create_routing_table(),
    broadcast_threshold: 3,
    max_hops: max_hops,
  }
}

pub fn flood_message(mut simulator: NetworkSimulator, message: NetworkMessage, max_hops: Int) -> NetworkSimulator {
  if message.ttl <= 0 || max_hops <= 0 {
    return simulator
  }
  
  let node_ids = simulator.nodes.keys()
  
  for source_id in node_ids {
    match simulator.nodes.get(source_id) {
      None => (),
      Some(source_node) => {
        let has_message = source_node.received_messages.any(fn(m) {
          m.message_id == message.message_id
        })
        
        if not has_message {
          for neighbor_id in source_node.neighbors {
            match simulator.nodes.get(neighbor_id) {
              None => (),
              Some(mut neighbor_node) => {
                let new_message = {
                  message with 
                    ttl: message.ttl - 1
                }
                neighbor_node = receive_message(neighbor_node, new_message)
                simulator.nodes.insert(neighbor_id, neighbor_node)
              }
            }
          }
        }
      }
    }
  }
  
  simulator
}

pub fn aggregate_data_from_neighbors(simulator: NetworkSimulator, node_id: String, message_type: MessageType) -> Array<NetworkMessage> {
  match simulator.nodes.get(node_id) {
    None => [],
    Some(node) => {
      node.received_messages.filter(fn(m) {
        m.message_type == message_type
      })
    }
  }
}

pub fn simulate_heartbeat(mut simulator: NetworkSimulator, current_time: Int64) -> NetworkSimulator {
  let node_ids = simulator.nodes.keys()
  
  for node_id in node_ids {
    match simulator.nodes.get(node_id) {
      None => (),
      Some(node) => {
        let heartbeat_msg: NetworkMessage = {
          message_id: "hb_" + node_id + "_" + current_time.to_string(),
          source_node: node_id,
          target_node: "broadcast",
          message_type: Heartbeat,
          timestamp: current_time,
          payload: "",
          ttl: 2,
        }
        simulator = broadcast_message(simulator, node_id, heartbeat_msg)
      }
    }
  }
  
  simulator
}

pub fn check_node_connectivity(simulator: NetworkSimulator, timeout_ms: Int64, current_time: Int64) -> HashMap<String, Bool> {
  let mut result: HashMap<String, Bool> = @hashmap.new()
  let node_ids = simulator.nodes.keys()
  
  for node_id in node_ids {
    match simulator.nodes.get(node_id) {
      None => (),
      Some(node) => {
        let has_recent_heartbeat = node.received_messages.any(fn(m) {
          m.message_type == Heartbeat && 
          current_time - m.timestamp < timeout_ms
        })
        result.insert(node_id, has_recent_heartbeat)
      }
    }
  }
  
  result
}

pub fn create_message_id(prefix: String, timestamp: Int64) -> String {
  prefix + "_" + timestamp.to_string() + "_" + @random.int(1000).to_string()
}

pub fn create_data_message(source: String, target: String, payload: String, timestamp: Int64) -> NetworkMessage {
  {
    message_id: create_message_id("data", timestamp),
    source_node: source,
    target_node: target,
    message_type: DataResponse,
    timestamp: timestamp,
    payload: payload,
    ttl: 5,
  }
}

pub fn create_alert_message(source: String, alert: Alert, timestamp: Int64) -> NetworkMessage {
  {
    message_id: create_message_id("alert", timestamp),
    source_node: source,
    target_node: "broadcast",
    message_type: Alert,
    timestamp: timestamp,
    payload: alert.description,
    ttl: 3,
  }
}

pub fn create_task_message(source: String, target: String, task: Task, timestamp: Int64) -> NetworkMessage {
  {
    message_id: create_message_id("task", timestamp),
    source_node: source,
    target_node: target,
    message_type: TaskAssignment,
    timestamp: timestamp,
    payload: task.task_id,
    ttl: 2,
  }
}

pub fn serialize_reading(reading: SensorReading) -> String {
  reading.sensor_id + "|" + 
  reading.timestamp.to_string() + "|" + 
  reading.value.to_string() + "|" + 
  reading.quality.to_string()
}

pub fn deserialize_reading(data: String) -> Option<SensorReading> {
  let parts = data.split("|")
  if parts.length() < 4 {
    None
  } else {
    match Int64::parse(parts[1]) {
      None => None,
      Some(timestamp) => {
        match Double::parse(parts[2]) {
          None => None,
          Some(value) => {
            match Double::parse(parts[3]) {
              None => None,
              Some(quality) => {
                Some({
                  timestamp: timestamp,
                  sensor_id: parts[0],
                  sensor_type: Microphone,
                  value: value,
                  raw_value: None,
                  quality: quality,
                })
              }
            }
          }
        }
      }
    }
  }
}
