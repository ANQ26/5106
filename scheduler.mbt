pub enum TaskPriority {
  Lowest
  Low
  Normal
  High
  Highest
  RealTime
} derive(Debug, Eq, Hash, Ord)

pub enum SchedulingError {
  TaskNotFound
  NodeNotFound
  NodeUnavailable
  InsufficientResources
  DeadlineViolation
  DependencyNotMet
  TaskAlreadyRunning
  TaskAlreadyCompleted
  InvalidTaskState
  TimeoutExceeded
  NetworkError
  HeartbeatTimeout
} derive(Debug, Eq, Hash)

pub struct TaskResource {
  cpu_cores: Double
  memory_mb: Double
  storage_mb: Double
  network_bandwidth: Double
  battery_usage: Double
} derive(Debug)

pub struct TaskDependency {
  task_id: String
  requires_completion: Bool
  requires_success: Bool
} derive(Debug)

pub struct TaskHeartbeatInfo {
  last_heartbeat: Int64
  heartbeat_count: Int
  missed_heartbeats: Int
  progress: Double
  estimated_remaining_ms: Int64
} derive(Debug)

pub struct Task {
  task_id: String
  task_type: TaskType
  priority: TaskPriority
  status: TaskStatus
  assigned_node: Option<String>
  parameters: HashMap<String, String>
  created_at: Int64
  deadline: Option<Int64>
  timeout_ms: Int64
  resources: TaskResource
  dependencies: Array<TaskDependency>
  retry_count: Int
  max_retries: Int
  heartbeat_info: TaskHeartbeatInfo
  error_message: Option<String>
} derive(Debug)

pub struct NodeHealthStatus {
  is_healthy: Bool
  last_heartbeat: Int64
  heartbeat_interval_ms: Int
  missed_heartbeats: Int
  cpu_temperature: Option<Double>
  network_latency_ms: Option<Int>
  packet_loss_rate: Option<Double>
} derive(Debug)

pub struct NodeCapability {
  node_id: String
  cpu_capacity: Double
  cpu_cores: Int
  memory_capacity_mb: Double
  storage_capacity_mb: Double
  battery_level: Double
  battery_capacity: Double
  current_cpu_load: Double
  current_memory_usage_mb: Double
  current_storage_usage_mb: Double
  supported_task_types: Array<TaskType>
  is_available: Bool
  health_status: NodeHealthStatus
  running_tasks: Array<String>
  total_tasks_completed: Int
  total_tasks_failed: Int
} derive(Debug)

pub struct TaskQueue {
  pending_tasks: Array<Task>
  pending_task_index: HashMap<String, Int>
  running_tasks: HashMap<String, Task>
  completed_tasks: Array<Task>
  completed_task_index: HashMap<String, Int>
  failed_tasks: Array<Task>
  failed_task_index: HashMap<String, Int>
  max_pending: Int
  max_history: Int
}

pub struct SchedulingLog {
  timestamp: Int64
  log_level: LogLevel
  message: String
  task_id: Option<String>
  node_id: Option<String>
  error: Option<SchedulingError>
} derive(Debug)

pub enum LogLevel {
  Debug
  Info
  Warning
  Error
  Critical
} derive(Debug, Eq, Hash, Ord)

pub struct LoadBalancerConfig {
  target_load: Double
  max_load: Double
  min_load: Double
  auto_adjust_enabled: Bool
  adjustment_factor: Double
  history_window_size: Int
} derive(Debug)

pub struct TaskScheduler {
  task_queue: TaskQueue
  node_capabilities: HashMap<String, NodeCapability>
  scheduling_strategy: SchedulingStrategy
  task_assignments: HashMap<String, String>
  load_threshold: Double
  round_robin_index: Int
  scheduling_logs: Array<SchedulingLog>
  max_logs: Int
  heartbeat_timeout_ms: Int64
  task_timeout_default_ms: Int64
  load_balancer_config: LoadBalancerConfig
  node_blacklist: HashMap<String, Int64>
  blacklist_duration_ms: Int64
}

pub enum SchedulingStrategy {
  RoundRobin
  LeastLoaded
  BestFit
  FirstFit
  PriorityBased
  EnergyAware
  LatencyAware
  Hybrid
}

pub struct ScheduleResult {
  task_id: String
  assigned_node: Option<String>
  status: ScheduleStatus
  reason: String
  timestamp: Int64
  error: Option<SchedulingError>
}

pub enum ScheduleStatus {
  Assigned
  Queued
  Rejected
  Failed
  Retrying
}

pub struct TaskMonitor {
  task_progress: HashMap<String, Double>
  task_start_time: HashMap<String, Int64>
  task_end_time: HashMap<String, Int64>
  heartbeat_interval: Int
}

pub struct RemoteNode {
  node_id: String
  address: String
  port: Int
  is_connected: Bool
  capabilities: Option<NodeCapability>
  last_ping_time: Int64
  ping_interval_ms: Int
  pending_forwarded_tasks: Array<String>
}

pub struct CooperativeScheduler {
  local_scheduler: TaskScheduler
  remote_nodes: HashMap<String, RemoteNode>
  cooperation_threshold: Double
  task_redistribution_enabled: Bool
  max_remote_forward_attempts: Int
  forward_timeout_ms: Int64
}

pub struct ResourceValidationResult {
  is_valid: Bool
  cpu_sufficient: Bool
  memory_sufficient: Bool
  storage_sufficient: Bool
  battery_sufficient: Bool
  message: String
}

pub struct DependencyValidationResult {
  is_valid: Bool
  failed_dependencies: Array<String>
  incomplete_dependencies: Array<String>
}

pub fn create_task_resource(
  cpu_cores: Double,
  memory_mb: Double,
  storage_mb: Double,
  network_bandwidth: Double,
  battery_usage: Double
) -> TaskResource {
  {
    cpu_cores: cpu_cores,
    memory_mb: memory_mb,
    storage_mb: storage_mb,
    network_bandwidth: network_bandwidth,
    battery_usage: battery_usage,
  }
}

pub fn create_light_task_resource() -> TaskResource {
  create_task_resource(0.1, 10.0, 0.0, 0.0, 0.01)
}

pub fn create_medium_task_resource() -> TaskResource {
  create_task_resource(0.5, 50.0, 10.0, 0.1, 0.05)
}

pub fn create_heavy_task_resource() -> TaskResource {
  create_task_resource(1.0, 200.0, 100.0, 1.0, 0.2)
}

pub fn create_task_dependency(task_id: String, requires_completion: Bool, requires_success: Bool) -> TaskDependency {
  {
    task_id: task_id,
    requires_completion: requires_completion,
    requires_success: requires_success,
  }
}

pub fn create_task_heartbeat_info(created_at: Int64) -> TaskHeartbeatInfo {
  {
    last_heartbeat: created_at,
    heartbeat_count: 0,
    missed_heartbeats: 0,
    progress: 0.0,
    estimated_remaining_ms: -1L,
  }
}

pub fn create_node_health_status(heartbeat_interval_ms: Int) -> NodeHealthStatus {
  {
    is_healthy: true,
    last_heartbeat: 0L,
    heartbeat_interval_ms: heartbeat_interval_ms,
    missed_heartbeats: 0,
    cpu_temperature: None,
    network_latency_ms: None,
    packet_loss_rate: None,
  }
}

pub fn create_node_capability(
  node_id: String,
  cpu_capacity: Double,
  cpu_cores: Int,
  memory_capacity_mb: Double,
  storage_capacity_mb: Double,
  battery_capacity: Double,
  supported_types: Array<TaskType>
) -> NodeCapability {
  {
    node_id: node_id,
    cpu_capacity: cpu_capacity,
    cpu_cores: cpu_cores,
    memory_capacity_mb: memory_capacity_mb,
    storage_capacity_mb: storage_capacity_mb,
    battery_level: battery_capacity,
    battery_capacity: battery_capacity,
    current_cpu_load: 0.0,
    current_memory_usage_mb: 0.0,
    current_storage_usage_mb: 0.0,
    supported_task_types: supported_types,
    is_available: true,
    health_status: create_node_health_status(5000),
    running_tasks: [],
    total_tasks_completed: 0,
    total_tasks_failed: 0,
  }
}

pub fn create_task_queue(max_pending: Int, max_history: Int) -> TaskQueue {
  {
    pending_tasks: [],
    pending_task_index: @hashmap.new(),
    running_tasks: @hashmap.new(),
    completed_tasks: [],
    completed_task_index: @hashmap.new(),
    failed_tasks: [],
    failed_task_index: @hashmap.new(),
    max_pending: max_pending,
    max_history: max_history,
  }
}

pub fn create_load_balancer_config() -> LoadBalancerConfig {
  {
    target_load: 0.7,
    max_load: 0.95,
    min_load: 0.2,
    auto_adjust_enabled: true,
    adjustment_factor: 0.1,
    history_window_size: 100,
  }
}

pub fn create_task_scheduler(strategy: SchedulingStrategy, load_threshold: Double) -> TaskScheduler {
  {
    task_queue: create_task_queue(1000, 10000),
    node_capabilities: @hashmap.new(),
    scheduling_strategy: strategy,
    task_assignments: @hashmap.new(),
    load_threshold: load_threshold,
    round_robin_index: 0,
    scheduling_logs: [],
    max_logs: 10000,
    heartbeat_timeout_ms: 30000L,
    task_timeout_default_ms: 300000L,
    load_balancer_config: create_load_balancer_config(),
    node_blacklist: @hashmap.new(),
    blacklist_duration_ms: 60000L,
  }
}

pub fn log_message(
  mut scheduler: TaskScheduler,
  level: LogLevel,
  message: String,
  task_id: Option<String>,
  node_id: Option<String>,
  error: Option<SchedulingError>,
  timestamp: Int64
) -> TaskScheduler {
  let log: SchedulingLog = {
    timestamp: timestamp,
    log_level: level,
    message: message,
    task_id: task_id,
    node_id: node_id,
    error: error,
  }
  
  if scheduler.scheduling_logs.length() >= scheduler.max_logs {
    scheduler.scheduling_logs.remove_at(0)
  }
  scheduler.scheduling_logs.push(log)
  
  if level >= Warning {
    let level_str = match level {
      Warning => "WARNING",
      Error => "ERROR",
      Critical => "CRITICAL",
      _ => "INFO"
    }
    println("[" + level_str + "] " + message)
  }
  
  scheduler
}

pub fn register_node(mut scheduler: TaskScheduler, capability: NodeCapability) -> TaskScheduler {
  let timestamp = Int64::from(0)
  scheduler.node_capabilities.insert(capability.node_id, capability)
  
  scheduler = log_message(
    scheduler,
    Info,
    "Node registered: " + capability.node_id,
    None,
    Some(capability.node_id),
    None,
    timestamp
  )
  
  scheduler
}

pub fn unregister_node(mut scheduler: TaskScheduler, node_id: String, timestamp: Int64) -> TaskScheduler {
  match scheduler.node_capabilities.get(node_id) {
    None => scheduler,
    Some(cap) => {
      for task_id in cap.running_tasks {
        scheduler = mark_task_for_reshcedule(scheduler, task_id, timestamp)
      }
      
      scheduler.node_capabilities.remove(node_id)
      
      scheduler = log_message(
        scheduler,
        Warning,
        "Node unregistered: " + node_id,
        None,
        Some(node_id),
        None,
        timestamp
      )
      
      scheduler
    }
  }
}

fn mark_task_for_reshcedule(mut scheduler: TaskScheduler, task_id: String, timestamp: Int64) -> TaskScheduler {
  match scheduler.task_queue.running_tasks.get(task_id) {
    None => scheduler,
    Some(mut task) => {
      task.status = Pending
      task.assigned_node = None
      task.error_message = Some("Rescheduled due to node unavailability")
      
      scheduler.task_queue.running_tasks.remove(task_id)
      
      if scheduler.task_queue.pending_tasks.length() < scheduler.task_queue.max_pending {
        let idx = scheduler.task_queue.pending_tasks.length()
        scheduler.task_queue.pending_tasks.push(task)
        scheduler.task_queue.pending_task_index.insert(task_id, idx)
      }
      
      scheduler = log_message(
        scheduler,
        Warning,
        "Task marked for reschedule: " + task_id,
        Some(task_id),
        None,
        None,
        timestamp
      )
      
      scheduler
    }
  }
}

pub fn validate_dependencies(scheduler: TaskScheduler, task: Task) -> DependencyValidationResult {
  let mut failed: Array<String> = []
  let mut incomplete: Array<String> = []
  
  for dep in task.dependencies {
    let dep_status = get_task_status_hash(scheduler, dep.task_id)
    
    match dep_status {
      None => {
        incomplete.push(dep.task_id)
      },
      Some(status) => {
        if dep.requires_completion {
          if status != Completed && status != Failed {
            incomplete.push(dep.task_id)
          } else if dep.requires_success && status == Failed {
            failed.push(dep.task_id)
          }
        }
      }
    }
  }
  
  let is_valid = failed.length() == 0 && incomplete.length() == 0
  
  {
    is_valid: is_valid,
    failed_dependencies: failed,
    incomplete_dependencies: incomplete,
  }
}

pub fn validate_resources(cap: NodeCapability, task: Task) -> ResourceValidationResult {
  let available_cpu = cap.cpu_capacity - cap.current_cpu_load
  let cpu_sufficient = available_cpu >= task.resources.cpu_cores
  
  let available_memory = cap.memory_capacity_mb - cap.current_memory_usage_mb
  let memory_sufficient = available_memory >= task.resources.memory_mb
  
  let available_storage = cap.storage_capacity_mb - cap.current_storage_usage_mb
  let storage_sufficient = available_storage >= task.resources.storage_mb
  
  let battery_sufficient = cap.battery_level >= task.resources.battery_usage
  
  let mut messages: Array<String> = []
  if not cpu_sufficient {
    messages.push("CPU insufficient")
  }
  if not memory_sufficient {
    messages.push("Memory insufficient")
  }
  if not storage_sufficient {
    messages.push("Storage insufficient")
  }
  if not battery_sufficient {
    messages.push("Battery insufficient")
  }
  
  let message = if messages.length() == 0 {
    "All resources sufficient"
  } else {
    messages.join(", ")
  }
  
  {
    is_valid: cpu_sufficient && memory_sufficient && storage_sufficient && battery_sufficient,
    cpu_sufficient: cpu_sufficient,
    memory_sufficient: memory_sufficient,
    storage_sufficient: storage_sufficient,
    battery_sufficient: battery_sufficient,
    message: message,
  }
}

pub fn validate_deadline(task: Task, current_time: Int64) -> Bool {
  match task.deadline {
    None => true,
    Some(deadline) => current_time < deadline
  }
}

pub fn submit_task(mut scheduler: TaskScheduler, task: Task) -> (TaskScheduler, ScheduleResult) {
  let timestamp = task.created_at
  
  let dep_result = validate_dependencies(scheduler, task)
  if not dep_result.is_valid {
    let message = "Dependency validation failed. Failed: " + 
                  dep_result.failed_dependencies.length().to_string() + 
                  ", Incomplete: " + dep_result.incomplete_dependencies.length().to_string()
    
    scheduler = log_message(
      scheduler,
      Warning,
      message,
      Some(task.task_id),
      None,
      Some(DependencyNotMet),
      timestamp
    )
    
    let result: ScheduleResult = {
      task_id: task.task_id,
      assigned_node: None,
      status: Rejected,
      reason: message,
      timestamp: timestamp,
      error: Some(DependencyNotMet),
    }
    (scheduler, result)
  }
  
  if not validate_deadline(task, timestamp) {
    let message = "Task deadline already passed"
    
    scheduler = log_message(
      scheduler,
      Warning,
      message,
      Some(task.task_id),
      None,
      Some(DeadlineViolation),
      timestamp
    )
    
    let result: ScheduleResult = {
      task_id: task.task_id,
      assigned_node: None,
      status: Rejected,
      reason: message,
      timestamp: timestamp,
      error: Some(DeadlineViolation),
    }
    (scheduler, result)
  }
  
  if scheduler.task_queue.pending_tasks.length() >= scheduler.task_queue.max_pending {
    let message = "Task queue is full"
    
    scheduler = log_message(
      scheduler,
      Error,
      message,
      Some(task.task_id),
      None,
      None,
      timestamp
    )
    
    let result: ScheduleResult = {
      task_id: task.task_id,
      assigned_node: None,
      status: Rejected,
      reason: message,
      timestamp: timestamp,
      error: None,
    }
    (scheduler, result)
  }
  
  let idx = scheduler.task_queue.pending_tasks.length()
  scheduler.task_queue.pending_tasks.push(task)
  scheduler.task_queue.pending_task_index.insert(task.task_id, idx)
  
  scheduler = log_message(
    scheduler,
    Info,
    "Task submitted: " + task.task_id,
    Some(task.task_id),
    None,
    None,
    timestamp
  )
  
  let result: ScheduleResult = {
    task_id: task.task_id,
    assigned_node: None,
    status: Queued,
    reason: "Task added to pending queue",
    timestamp: timestamp,
    error: None,
  }
  
  (scheduler, result)
}

pub fn schedule_pending_tasks(mut scheduler: TaskScheduler, current_time: Int64) -> (TaskScheduler, Array<ScheduleResult>) {
  let mut results: Array<ScheduleResult> = []
  
  let mut i = 0
  while i < scheduler.task_queue.pending_tasks.length() {
    let task = scheduler.task_queue.pending_tasks[i]
    
    if not validate_deadline(task, current_time) {
      scheduler.task_queue.pending_tasks.remove_at(i)
      scheduler.task_queue.pending_task_index.remove(task.task_id)
      
      if scheduler.task_queue.failed_tasks.length() < scheduler.task_queue.max_history {
        let mut failed_task = task
        failed_task.status = Failed
        failed_task.error_message = Some("Deadline expired")
        let idx = scheduler.task_queue.failed_tasks.length()
        scheduler.task_queue.failed_tasks.push(failed_task)
        scheduler.task_queue.failed_task_index.insert(task.task_id, idx)
      }
      
      scheduler = log_message(
        scheduler,
        Warning,
        "Task deadline expired: " + task.task_id,
        Some(task.task_id),
        None,
        Some(DeadlineViolation),
        current_time
      )
      
      let result: ScheduleResult = {
        task_id: task.task_id,
        assigned_node: None,
        status: Failed,
        reason: "Deadline expired",
        timestamp: current_time,
        error: Some(DeadlineViolation),
      }
      results.push(result)
    } else {
      let (new_scheduler, result) = assign_task(scheduler, task, current_time)
      scheduler = new_scheduler
      results.push(result)
      
      if result.status == Assigned {
        scheduler.task_queue.pending_tasks.remove_at(i)
        scheduler.task_queue.pending_task_index.remove(task.task_id)
      } else {
        i = i + 1
      }
    }
  }
  
  (scheduler, results)
}

fn assign_task(scheduler: TaskScheduler, task: Task, current_time: Int64) -> (TaskScheduler, ScheduleResult) {
  let available_nodes = get_available_nodes(scheduler, task.task_type)
  
  if available_nodes.length() == 0 {
    let result: ScheduleResult = {
      task_id: task.task_id,
      assigned_node: None,
      status: Queued,
      reason: "No available nodes for task type",
      timestamp: current_time,
      error: None,
    }
    (scheduler, result)
  } else {
    let eligible_nodes = filter_nodes_by_resources(scheduler, available_nodes, task)
    
    if eligible_nodes.length() == 0 {
      let result: ScheduleResult = {
        task_id: task.task_id,
        assigned_node: None,
        status: Queued,
        reason: "No nodes with sufficient resources",
        timestamp: current_time,
        error: Some(InsufficientResources),
      }
      (scheduler, result)
    } else {
      let (scheduler_after_select, selected_node) = select_node(scheduler, eligible_nodes, task)
      
      match selected_node {
        None => {
          let result: ScheduleResult = {
            task_id: task.task_id,
            assigned_node: None,
            status: Queued,
            reason: "No suitable node found",
            timestamp: current_time,
            error: None,
          }
          (scheduler_after_select, result)
        },
        Some(node_id) => {
          let (mut updated_scheduler, assigned) = assign_to_node(scheduler_after_select, task, node_id, current_time)
          if assigned {
            let result: ScheduleResult = {
              task_id: task.task_id,
              assigned_node: Some(node_id),
              status: Assigned,
              reason: "Task assigned to node: " + node_id,
              timestamp: current_time,
              error: None,
            }
            
            updated_scheduler = log_message(
              updated_scheduler,
              Info,
              "Task " + task.task_id + " assigned to " + node_id,
              Some(task.task_id),
              Some(node_id),
              None,
              current_time
            )
            
            (updated_scheduler, result)
          } else {
            let result: ScheduleResult = {
              task_id: task.task_id,
              assigned_node: None,
              status: Failed,
              reason: "Failed to assign task",
              timestamp: current_time,
              error: Some(NodeUnavailable),
            }
            (updated_scheduler, result)
          }
        }
      }
    }
  }
}

fn filter_nodes_by_resources(scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> Array<String> {
  let mut result: Array<String> = []
  
  for node_id in nodes {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        let validation = validate_resources(cap, task)
        if validation.is_valid {
          result.push(node_id)
        }
      }
    }
  }
  
  result
}

fn get_available_nodes(scheduler: TaskScheduler, task_type: TaskType) -> Array<String> {
  let mut result: Array<String> = []
  let node_ids = scheduler.node_capabilities.keys()
  
  for node_id in node_ids {
    match scheduler.node_blacklist.get(node_id) {
      Some(blacklist_time) => {
        let current_time = 0L
        if current_time < blacklist_time {
          continue
        }
      },
      None => ()
    }
    
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.is_available && 
           cap.health_status.is_healthy &&
           cap.current_cpu_load < scheduler.load_threshold &&
           cap.supported_task_types.contains(task_type) {
          result.push(node_id)
        }
      }
    }
  }
  
  result
}

fn select_node(mut scheduler: TaskScheduler, available_nodes: Array<String>, task: Task) -> (TaskScheduler, Option<String>) {
  if available_nodes.length() == 0 {
    (scheduler, None)
  } else {
    match scheduler.scheduling_strategy {
      RoundRobin => select_round_robin(scheduler, available_nodes),
      LeastLoaded => (scheduler, select_least_loaded(scheduler, available_nodes)),
      BestFit => (scheduler, select_best_fit(scheduler, available_nodes, task)),
      FirstFit => (scheduler, select_first_fit(scheduler, available_nodes, task)),
      PriorityBased => {
        match select_priority_based(scheduler, available_nodes, task) {
          (new_scheduler, result) => (new_scheduler, result)
        }
      },
      EnergyAware => (scheduler, select_energy_aware(scheduler, available_nodes)),
      LatencyAware => (scheduler, select_latency_aware(scheduler, available_nodes)),
      Hybrid => (scheduler, select_hybrid(scheduler, available_nodes, task))
    }
  }
}

fn select_round_robin(mut scheduler: TaskScheduler, nodes: Array<String>) -> (TaskScheduler, Option<String>) {
  if nodes.length() == 0 {
    (scheduler, None)
  } else {
    let idx = scheduler.round_robin_index % nodes.length()
    let selected = nodes[idx]
    
    scheduler.round_robin_index = (scheduler.round_robin_index + 1) % nodes.length()
    
    (scheduler, Some(selected))
  }
}

fn select_least_loaded(scheduler: TaskScheduler, nodes: Array<String>) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let mut best_node = nodes[0]
    let mut min_load = 1.0
    
    for node_id in nodes {
      match scheduler.node_capabilities.get(node_id) {
        None => (),
        Some(cap) => {
          let combined_load = calculate_combined_load(cap)
          if combined_load < min_load {
            min_load = combined_load
            best_node = node_id
          }
        }
      }
    }
    
    Some(best_node)
  }
}

fn calculate_combined_load(cap: NodeCapability) -> Double {
  let cpu_load = cap.current_cpu_load / cap.cpu_capacity
  let memory_load = cap.current_memory_usage_mb / cap.memory_capacity_mb
  let battery_factor = 1.0 - cap.battery_level
  
  cpu_load * 0.5 + memory_load * 0.3 + battery_factor * 0.2
}

fn select_best_fit(scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let mut best_node = nodes[0]
    let mut best_score = -1.0
    
    for node_id in nodes {
      match scheduler.node_capabilities.get(node_id) {
        None => (),
        Some(cap) => {
          let score = calculate_node_score(cap, task)
          if score > best_score {
            best_score = score
            best_node = node_id
          }
        }
      }
    }
    
    Some(best_node)
  }
}

fn calculate_node_score(cap: NodeCapability, task: Task) -> Double {
  let cpu_available = cap.cpu_capacity - cap.current_cpu_load
  let cpu_score = if cpu_available >= task.resources.cpu_cores {
    (cpu_available - task.resources.cpu_cores) / cap.cpu_capacity
  } else {
    -1.0
  }
  
  let memory_available = cap.memory_capacity_mb - cap.current_memory_usage_mb
  let memory_score = if memory_available >= task.resources.memory_mb {
    (memory_available - task.resources.memory_mb) / cap.memory_capacity_mb
  } else {
    -1.0
  }
  
  let battery_score = cap.battery_level / cap.battery_capacity
  
  let health_penalty = if cap.health_status.missed_heartbeats > 0 {
    0.1 * cap.health_status.missed_heartbeats.to_double()
  } else {
    0.0
  }
  
  cpu_score * 0.4 + memory_score * 0.3 + battery_score * 0.2 - health_penalty
}

fn select_first_fit(scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> Option<String> {
  for node_id in nodes {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        let validation = validate_resources(cap, task)
        if validation.is_valid {
          let target_load = scheduler.load_balancer_config.target_load
          if cap.current_cpu_load < target_load {
            return Some(node_id)
          }
        }
      }
    }
  }
  
  if nodes.length() > 0 {
    Some(nodes[0])
  } else {
    None
  }
}

fn select_priority_based(mut scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> (TaskScheduler, Option<String>) {
  match task.priority {
    RealTime => (scheduler, select_least_loaded(scheduler, nodes)),
    Highest => (scheduler, select_best_fit(scheduler, nodes, task)),
    High => (scheduler, select_least_loaded(scheduler, nodes)),
    Normal => {
      let (new_scheduler, result) = select_round_robin(scheduler, nodes)
      (new_scheduler, result)
    },
    Low => (scheduler, select_energy_aware(scheduler, nodes)),
    Lowest => (scheduler, select_energy_aware(scheduler, nodes))
  }
}

fn select_round_robin_immutable(scheduler: TaskScheduler, nodes: Array<String>) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let idx = scheduler.round_robin_index % nodes.length()
    Some(nodes[idx])
  }
}

fn select_energy_aware(scheduler: TaskScheduler, nodes: Array<String>) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let mut best_node = nodes[0]
    let mut best_score = 0.0
    
    for node_id in nodes {
      match scheduler.node_capabilities.get(node_id) {
        None => (),
        Some(cap) => {
          let battery_ratio = cap.battery_level / cap.battery_capacity
          let load_factor = 1.0 - cap.current_cpu_load
          let energy_score = battery_ratio * load_factor
          
          if energy_score > best_score {
            best_score = energy_score
            best_node = node_id
          }
        }
      }
    }
    
    Some(best_node)
  }
}

fn select_latency_aware(scheduler: TaskScheduler, nodes: Array<String>) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let mut best_node = nodes[0]
    let mut best_latency = 999999
    
    for node_id in nodes {
      match scheduler.node_capabilities.get(node_id) {
        None => (),
        Some(cap) => {
          let latency = match cap.health_status.network_latency_ms {
            None => 100,
            Some(l) => l
          }
          
          if latency < best_latency {
            best_latency = latency
            best_node = node_id
          }
        }
      }
    }
    
    Some(best_node)
  }
}

fn select_hybrid(scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> Option<String> {
  let least_loaded = select_least_loaded(scheduler, nodes)
  let energy_aware = select_energy_aware(scheduler, nodes)
  
  match task.priority {
    RealTime => least_loaded,
    High => least_loaded,
    Normal => energy_aware,
    _ => energy_aware
  }
}

fn assign_to_node(mut scheduler: TaskScheduler, mut task: Task, node_id: String, current_time: Int64) -> (TaskScheduler, Bool) {
  match scheduler.node_capabilities.get(node_id) {
    None => (scheduler, false),
    Some(mut cap) => {
      let validation = validate_resources(cap, task)
      if not validation.is_valid {
        scheduler = log_message(
          scheduler,
          Warning,
          "Resource validation failed for node " + node_id + ": " + validation.message,
          Some(task.task_id),
          Some(node_id),
          Some(InsufficientResources),
          current_time
        )
        (scheduler, false)
      } else {
        task.status = Running
        task.assigned_node = Some(node_id)
        task.heartbeat_info = create_task_heartbeat_info(current_time)
        
        scheduler.task_queue.running_tasks.insert(task.task_id, task)
        scheduler.task_assignments.insert(task.task_id, node_id)
        
        cap.current_cpu_load = cap.current_cpu_load + task.resources.cpu_cores
        cap.current_memory_usage_mb = cap.current_memory_usage_mb + task.resources.memory_mb
        cap.current_storage_usage_mb = cap.current_storage_usage_mb + task.resources.storage_mb
        cap.running_tasks.push(task.task_id)
        
        scheduler.node_capabilities.insert(node_id, cap)
        
        (scheduler, true)
      }
    }
  }
}

pub fn update_task_heartbeat(
  mut scheduler: TaskScheduler,
  task_id: String,
  progress: Double,
  current_time: Int64
) -> TaskScheduler {
  match scheduler.task_queue.running_tasks.get(task_id) {
    None => {
      scheduler = log_message(
        scheduler,
        Warning,
        "Task not found for heartbeat: " + task_id,
        Some(task_id),
        None,
        Some(TaskNotFound),
        current_time
      )
      scheduler
    },
    Some(mut task) => {
      task.heartbeat_info.last_heartbeat = current_time
      task.heartbeat_info.heartbeat_count = task.heartbeat_info.heartbeat_count + 1
      task.heartbeat_info.missed_heartbeats = 0
      task.heartbeat_info.progress = progress
      
      scheduler.task_queue.running_tasks.insert(task_id, task)
      
      scheduler
    }
  }
}

pub fn check_task_timeouts(mut scheduler: TaskScheduler, current_time: Int64) -> (TaskScheduler, Array<String>) {
  let mut timed_out_tasks: Array<String> = []
  let running_ids = scheduler.task_queue.running_tasks.keys()
  
  for task_id in running_ids {
    match scheduler.task_queue.running_tasks.get(task_id) {
      None => (),
      Some(task) => {
        let heartbeat_timeout = current_time - task.heartbeat_info.last_heartbeat
        let task_timeout = current_time - task.created_at
        
        let mut timed_out = false
        let mut timeout_reason = ""
        
        if heartbeat_timeout > scheduler.heartbeat_timeout_ms {
          timed_out = true
          timeout_reason = "Heartbeat timeout"
        }
        
        if task_timeout > task.timeout_ms {
          timed_out = true
          timeout_reason = "Task execution timeout"
        }
        
        match task.deadline {
          None => (),
          Some(deadline) => {
            if current_time > deadline {
              timed_out = true
              timeout_reason = "Task deadline exceeded"
            }
          }
        }
        
        if timed_out {
          timed_out_tasks.push(task_id)
          
          scheduler = handle_task_timeout(scheduler, task_id, timeout_reason, current_time)
        }
      }
    }
  }
  
  (scheduler, timed_out_tasks)
}

fn handle_task_timeout(mut scheduler: TaskScheduler, task_id: String, reason: String, current_time: Int64) -> TaskScheduler {
  match scheduler.task_queue.running_tasks.get(task_id) {
    None => scheduler,
    Some(mut task) => {
      if task.retry_count < task.max_retries {
        task.retry_count = task.retry_count + 1
        task.status = Pending
        task.assigned_node = None
        task.error_message = Some(reason + " - Retry " + task.retry_count.to_string())
        
        scheduler.task_queue.running_tasks.remove(task_id)
        
        if scheduler.task_queue.pending_tasks.length() < scheduler.task_queue.max_pending {
          let idx = scheduler.task_queue.pending_tasks.length()
          scheduler.task_queue.pending_tasks.push(task)
          scheduler.task_queue.pending_task_index.insert(task_id, idx)
        }
        
        scheduler = log_message(
          scheduler,
          Warning,
          "Task timed out, retrying: " + task_id + " (" + reason + ")",
          Some(task_id),
          None,
          Some(TimeoutExceeded),
          current_time
        )
      } else {
        task.status = Failed
        task.error_message = Some(reason + " - Max retries exceeded")
        
        scheduler.task_queue.running_tasks.remove(task_id)
        
        if scheduler.task_queue.failed_tasks.length() < scheduler.task_queue.max_history {
          let idx = scheduler.task_queue.failed_tasks.length()
          scheduler.task_queue.failed_tasks.push(task)
          scheduler.task_queue.failed_task_index.insert(task_id, idx)
        }
        
        scheduler = log_message(
          scheduler,
          Error,
          "Task failed permanently: " + task_id + " (" + reason + ")",
          Some(task_id),
          None,
          Some(TimeoutExceeded),
          current_time
        )
      }
      
      match task.assigned_node {
        None => (),
        Some(node_id) => {
          scheduler = release_node_resources(scheduler, node_id, task, current_time)
        }
      }
      
      scheduler
    }
  }
}

pub fn check_node_health(mut scheduler: TaskScheduler, current_time: Int64) -> (TaskScheduler, Array<String>) {
  let mut failed_nodes: Array<String> = []
  let node_ids = scheduler.node_capabilities.keys()
  
  for node_id in node_ids {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(mut cap) => {
        let time_since_heartbeat = current_time - cap.health_status.last_heartbeat
        let heartbeat_threshold = Int64::from(cap.health_status.heartbeat_interval_ms * 3)
        
        if time_since_heartbeat > heartbeat_threshold && cap.health_status.last_heartbeat > 0L {
          cap.health_status.missed_heartbeats = cap.health_status.missed_heartbeats + 1
          
          if cap.health_status.missed_heartbeats >= 3 {
            cap.health_status.is_healthy = false
            cap.is_available = false
            failed_nodes.push(node_id)
            
            for task_id in cap.running_tasks {
              scheduler = mark_task_for_reshcedule(scheduler, task_id, current_time)
            }
            cap.running_tasks = []
            
            scheduler = log_message(
              scheduler,
              Critical,
              "Node marked as unhealthy: " + node_id,
              None,
              Some(node_id),
              Some(HeartbeatTimeout),
              current_time
            )
            
            scheduler.node_blacklist.insert(node_id, current_time + scheduler.blacklist_duration_ms)
          }
        }
        
        scheduler.node_capabilities.insert(node_id, cap)
      }
    }
  }
  
  (scheduler, failed_nodes)
}

pub fn update_node_heartbeat(mut scheduler: TaskScheduler, node_id: String, current_time: Int64) -> TaskScheduler {
  match scheduler.node_capabilities.get(node_id) {
    None => scheduler,
    Some(mut cap) => {
      cap.health_status.last_heartbeat = current_time
      cap.health_status.missed_heartbeats = 0
      cap.health_status.is_healthy = true
      cap.is_available = true
      
      scheduler.node_blacklist.remove(node_id)
      
      scheduler.node_capabilities.insert(node_id, cap)
      scheduler
    }
  }
}

fn release_node_resources(mut scheduler: TaskScheduler, node_id: String, task: Task, current_time: Int64) -> TaskScheduler {
  match scheduler.node_capabilities.get(node_id) {
    None => scheduler,
    Some(mut cap) => {
      cap.current_cpu_load = cap.current_cpu_load - task.resources.cpu_cores
      if cap.current_cpu_load < 0.0 {
        cap.current_cpu_load = 0.0
      }
      
      cap.current_memory_usage_mb = cap.current_memory_usage_mb - task.resources.memory_mb
      if cap.current_memory_usage_mb < 0.0 {
        cap.current_memory_usage_mb = 0.0
      }
      
      cap.current_storage_usage_mb = cap.current_storage_usage_mb - task.resources.storage_mb
      if cap.current_storage_usage_mb < 0.0 {
        cap.current_storage_usage_mb = 0.0
      }
      
      let mut running_idx = -1
      for i = 0; i < cap.running_tasks.length(); i = i + 1 {
        if cap.running_tasks[i] == task.task_id {
          running_idx = i
        }
      }
      if running_idx >= 0 {
        cap.running_tasks.remove_at(running_idx)
      }
      
      scheduler.node_capabilities.insert(node_id, cap)
      scheduler
    }
  }
}

pub fn complete_task(mut scheduler: TaskScheduler, task_id: String, success: Bool, current_time: Int64) -> TaskScheduler {
  match scheduler.task_queue.running_tasks.get(task_id) {
    None => {
      scheduler = log_message(
        scheduler,
        Warning,
        "Task not found for completion: " + task_id,
        Some(task_id),
        None,
        Some(TaskNotFound),
        current_time
      )
      scheduler
    },
    Some(mut task) => {
      match task.assigned_node {
        None => (),
        Some(node_id) => {
          scheduler = release_node_resources(scheduler, node_id, task, current_time)
          
          match scheduler.node_capabilities.get(node_id) {
            None => (),
            Some(mut cap) => {
              if success {
                cap.total_tasks_completed = cap.total_tasks_completed + 1
              } else {
                cap.total_tasks_failed = cap.total_tasks_failed + 1
              }
              scheduler.node_capabilities.insert(node_id, cap)
            }
          }
        }
      }
      
      if success {
        task.status = Completed
        
        if scheduler.task_queue.completed_tasks.length() >= scheduler.task_queue.max_history {
          let removed = scheduler.task_queue.completed_tasks.remove_at(0)
          scheduler.task_queue.completed_task_index.remove(removed.task_id)
        }
        let idx = scheduler.task_queue.completed_tasks.length()
        scheduler.task_queue.completed_tasks.push(task)
        scheduler.task_queue.completed_task_index.insert(task_id, idx)
        
        scheduler = log_message(
          scheduler,
          Info,
          "Task completed successfully: " + task_id,
          Some(task_id),
          task.assigned_node,
          None,
          current_time
        )
      } else {
        if task.retry_count < task.max_retries {
          task.retry_count = task.retry_count + 1
          task.status = Pending
          task.assigned_node = None
          
          scheduler.task_queue.running_tasks.remove(task_id)
          
          if scheduler.task_queue.pending_tasks.length() < scheduler.task_queue.max_pending {
            let idx = scheduler.task_queue.pending_tasks.length()
            scheduler.task_queue.pending_tasks.push(task)
            scheduler.task_queue.pending_task_index.insert(task_id, idx)
          }
          
          scheduler = log_message(
            scheduler,
            Warning,
            "Task failed, retrying: " + task_id,
            Some(task_id),
            None,
            None,
            current_time
          )
        } else {
          task.status = Failed
          
          if scheduler.task_queue.failed_tasks.length() >= scheduler.task_queue.max_history {
            let removed = scheduler.task_queue.failed_tasks.remove_at(0)
            scheduler.task_queue.failed_task_index.remove(removed.task_id)
          }
          let idx = scheduler.task_queue.failed_tasks.length()
          scheduler.task_queue.failed_tasks.push(task)
          scheduler.task_queue.failed_task_index.insert(task_id, idx)
          
          scheduler = log_message(
            scheduler,
            Error,
            "Task failed permanently: " + task_id,
            Some(task_id),
            None,
            None,
            current_time
          )
        }
      }
      
      scheduler.task_queue.running_tasks.remove(task_id)
      scheduler
    }
  }
}

pub fn get_task_status_hash(scheduler: TaskScheduler, task_id: String) -> Option<TaskStatus> {
  match scheduler.task_queue.running_tasks.get(task_id) {
    Some(task) => Some(task.status),
    None => {
      match scheduler.task_queue.pending_task_index.get(task_id) {
        Some(_) => Some(Pending),
        None => {
          match scheduler.task_queue.completed_task_index.get(task_id) {
            Some(_) => Some(Completed),
            None => {
              match scheduler.task_queue.failed_task_index.get(task_id) {
                Some(_) => Some(Failed),
                None => None
              }
            }
          }
        }
      }
    }
  }
}

pub fn get_task_full(scheduler: TaskScheduler, task_id: String) -> Option<Task> {
  match scheduler.task_queue.running_tasks.get(task_id) {
    Some(task) => Some(task),
    None => {
      match scheduler.task_queue.pending_task_index.get(task_id) {
        Some(idx) => {
          if idx >= 0 && idx < scheduler.task_queue.pending_tasks.length() {
            Some(scheduler.task_queue.pending_tasks[idx])
          } else {
            None
          }
        },
        None => {
          match scheduler.task_queue.completed_task_index.get(task_id) {
            Some(idx) => {
              if idx >= 0 && idx < scheduler.task_queue.completed_tasks.length() {
                Some(scheduler.task_queue.completed_tasks[idx])
              } else {
                None
              }
            },
            None => {
              match scheduler.task_queue.failed_task_index.get(task_id) {
                Some(idx) => {
                  if idx >= 0 && idx < scheduler.task_queue.failed_tasks.length() {
                    Some(scheduler.task_queue.failed_tasks[idx])
                  } else {
                    None
                  }
                },
                None => None
              }
            }
          }
        }
      }
    }
  }
}

pub fn create_task_monitor(heartbeat_interval: Int) -> TaskMonitor {
  {
    task_progress: @hashmap.new(),
    task_start_time: @hashmap.new(),
    task_end_time: @hashmap.new(),
    heartbeat_interval: heartbeat_interval,
  }
}

pub fn start_task_monitoring(mut monitor: TaskMonitor, task_id: String, start_time: Int64) -> TaskMonitor {
  monitor.task_progress.insert(task_id, 0.0)
  monitor.task_start_time.insert(task_id, start_time)
  monitor
}

pub fn update_task_progress_monitor(mut monitor: TaskMonitor, task_id: String, progress: Double) -> TaskMonitor {
  monitor.task_progress.insert(task_id, progress)
  monitor
}

pub fn complete_task_monitoring(mut monitor: TaskMonitor, task_id: String, end_time: Int64) -> TaskMonitor {
  monitor.task_end_time.insert(task_id, end_time)
  monitor
}

pub fn create_remote_node(node_id: String, address: String, port: Int) -> RemoteNode {
  {
    node_id: node_id,
    address: address,
    port: port,
    is_connected: false,
    capabilities: None,
    last_ping_time: 0L,
    ping_interval_ms: 5000,
    pending_forwarded_tasks: [],
  }
}

pub fn create_cooperative_scheduler(
  strategy: SchedulingStrategy,
  load_threshold: Double,
  remote_nodes_config: Array<(String, String, Int)>
) -> CooperativeScheduler {
  let mut remote_nodes: HashMap<String, RemoteNode> = @hashmap.new()
  
  for (node_id, address, port) in remote_nodes_config {
    let remote_node = create_remote_node(node_id, address, port)
    remote_nodes.insert(node_id, remote_node)
  }
  
  {
    local_scheduler: create_task_scheduler(strategy, load_threshold),
    remote_nodes: remote_nodes,
    cooperation_threshold: 0.85,
    task_redistribution_enabled: true,
    max_remote_forward_attempts: 3,
    forward_timeout_ms: 30000L,
  }
}

pub fn check_needs_cooperation(scheduler: CooperativeScheduler) -> Bool {
  let local_scheduler = scheduler.local_scheduler
  let node_ids = local_scheduler.node_capabilities.keys()
  
  for node_id in node_ids {
    match local_scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.current_cpu_load > scheduler.cooperation_threshold {
          return true
        }
      }
    }
  }
  
  local_scheduler.task_queue.pending_tasks.length() > 20
}

pub fn forward_task_to_remote(
  mut scheduler: CooperativeScheduler,
  task: Task,
  remote_node_id: String,
  current_time: Int64
) -> (CooperativeScheduler, Bool) {
  match scheduler.remote_nodes.get(remote_node_id) {
    None => (scheduler, false),
    Some(mut remote) => {
      if not remote.is_connected {
        (scheduler, false)
      } else {
        remote.pending_forwarded_tasks.push(task.task_id)
        scheduler.remote_nodes.insert(remote_node_id, remote)
        
        scheduler.local_scheduler = log_message(
          scheduler.local_scheduler,
          Info,
          "Forwarding task " + task.task_id + " to remote node " + remote_node_id,
          Some(task.task_id),
          Some(remote_node_id),
          None,
          current_time
        )
        
        (scheduler, true)
      }
    }
  }
}

pub fn redistribute_tasks(mut scheduler: CooperativeScheduler, current_time: Int64) -> (CooperativeScheduler, Int) {
  if not scheduler.task_redistribution_enabled {
    return (scheduler, 0)
  }
  
  let remote_node_ids = scheduler.remote_nodes.keys()
  let available_remotes: Array<String> = []
  
  for node_id in remote_node_ids {
    match scheduler.remote_nodes.get(node_id) {
      None => (),
      Some(remote) => {
        if remote.is_connected {
          available_remotes.push(node_id)
        }
      }
    }
  }
  
  if available_remotes.length() == 0 {
    return (scheduler, 0)
  }
  
  let mut redistributed = 0
  let pending = scheduler.local_scheduler.task_queue.pending_tasks
  
  let mut i = 0
  while i < pending.length() {
    let task = pending[i]
    
    if should_redistribute(scheduler, task) {
      let remote_idx = redistributed % available_remotes.length()
      let remote_node_id = available_remotes[remote_idx]
      
      let (new_scheduler, success) = forward_task_to_remote(scheduler, task, remote_node_id, current_time)
      scheduler = new_scheduler
      
      if success {
        pending.remove_at(i)
        scheduler.local_scheduler.task_queue.pending_task_index.remove(task.task_id)
        redistributed = redistributed + 1
      } else {
        i = i + 1
      }
    } else {
      i = i + 1
    }
  }
  
  (scheduler, redistributed)
}

fn should_redistribute(scheduler: CooperativeScheduler, task: Task) -> Bool {
  match task.priority {
    Lowest => true,
    Low => true,
    Normal => scheduler.local_scheduler.task_queue.pending_tasks.length() > 30,
    High => false,
    Highest => false,
    RealTime => false
  }
}

pub fn adjust_load_balancer_params(mut scheduler: TaskScheduler) -> TaskScheduler {
  if not scheduler.load_balancer_config.auto_adjust_enabled {
    return scheduler
  }
  
  let (avg_load, pending, running, _) = get_system_load(scheduler)
  
  let config = scheduler.load_balancer_config
  let mut new_config = config
  
  if avg_load > config.max_load {
    new_config.target_load = config.target_load - config.adjustment_factor
    if new_config.target_load < config.min_load {
      new_config.target_load = config.min_load
    }
  } else if avg_load < config.min_load {
    new_config.target_load = config.target_load + config.adjustment_factor
    if new_config.target_load > config.max_load {
      new_config.target_load = config.max_load
    }
  }
  
  if pending > 50 && running < 10 {
    new_config.target_load = new_config.target_load + config.adjustment_factor * 2.0
  }
  
  scheduler.load_balancer_config = new_config
  scheduler
}

pub fn get_system_load(scheduler: TaskScheduler) -> (Double, Int, Int, Int) {
  let node_ids = scheduler.node_capabilities.keys()
  let mut total_load = 0.0
  let mut active_nodes = 0
  
  for node_id in node_ids {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.is_available && cap.health_status.is_healthy {
          total_load = total_load + cap.current_cpu_load
          active_nodes = active_nodes + 1
        }
      }
    }
  }
  
  let avg_load = if active_nodes > 0 {
    total_load / active_nodes.to_double()
  } else {
    0.0
  }
  
  (
    avg_load,
    scheduler.task_queue.pending_tasks.length(),
    scheduler.task_queue.running_tasks.size(),
    scheduler.task_queue.completed_tasks.length()
  )
}

pub fn generate_task_id(prefix: String, timestamp: Int64) -> String {
  prefix + "_" + timestamp.to_string() + "_" + @random.int(10000).to_string()
}

pub fn create_task(
  task_type: TaskType,
  priority: TaskPriority,
  parameters: HashMap<String, String>,
  created_at: Int64,
  deadline: Option<Int64>,
  resources: TaskResource,
  dependencies: Array<TaskDependency>,
  max_retries: Int
) -> Task {
  {
    task_id: generate_task_id("task", created_at),
    task_type: task_type,
    priority: priority,
    status: Pending,
    assigned_node: None,
    parameters: parameters,
    created_at: created_at,
    deadline: deadline,
    timeout_ms: 300000L,
    resources: resources,
    dependencies: dependencies,
    retry_count: 0,
    max_retries: max_retries,
    heartbeat_info: create_task_heartbeat_info(created_at),
    error_message: None,
  }
}

pub fn create_simple_task(
  task_type: TaskType,
  priority: TaskPriority,
  created_at: Int64
) -> Task {
  let params: HashMap<String, String> = @hashmap.new()
  let resources = create_light_task_resource()
  let deps: Array<TaskDependency> = []
  
  create_task(task_type, priority, params, created_at, None, resources, deps, 3)
}

pub fn get_scheduling_statistics(scheduler: TaskScheduler) -> HashMap<String, Int> {
  let mut stats: HashMap<String, Int> = @hashmap.new()
  
  stats.insert("pending", scheduler.task_queue.pending_tasks.length())
  stats.insert("running", scheduler.task_queue.running_tasks.size())
  stats.insert("completed", scheduler.task_queue.completed_tasks.length())
  stats.insert("failed", scheduler.task_queue.failed_tasks.length())
  stats.insert("logs", scheduler.scheduling_logs.length())
  
  let node_ids = scheduler.node_capabilities.keys()
  let mut healthy_nodes = 0
  let mut unhealthy_nodes = 0
  
  for node_id in node_ids {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.health_status.is_healthy && cap.is_available {
          healthy_nodes = healthy_nodes + 1
        } else {
          unhealthy_nodes = unhealthy_nodes + 1
        }
      }
    }
  }
  
  stats.insert("healthy_nodes", healthy_nodes)
  stats.insert("unhealthy_nodes", unhealthy_nodes)
  
  stats
}

pub fn get_error_logs(scheduler: TaskScheduler, min_level: LogLevel) -> Array<SchedulingLog> {
  let mut result: Array<SchedulingLog> = []
  
  for log in scheduler.scheduling_logs {
    if log.log_level >= min_level {
      result.push(log)
    }
  }
  
  result
}

pub fn clear_old_logs(mut scheduler: TaskScheduler, before_time: Int64) -> TaskScheduler {
  let mut new_logs: Array<SchedulingLog> = []
  
  for log in scheduler.scheduling_logs {
    if log.timestamp >= before_time {
      new_logs.push(log)
    }
  }
  
  scheduler.scheduling_logs = new_logs
  scheduler
}

pub fn task_priority_to_int(priority: TaskPriority) -> Int {
  match priority {
    Lowest => 0,
    Low => 1,
    Normal => 2,
    High => 3,
    Highest => 4,
    RealTime => 5
  }
}

pub fn int_to_task_priority(value: Int) -> TaskPriority {
  match value {
    0 => Lowest,
    1 => Low,
    2 => Normal,
    3 => High,
    4 => Highest,
    5 => RealTime,
    _ => Normal
  }
}
