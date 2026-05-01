pub struct TaskQueue {
  pending_tasks: Array<Task>
  running_tasks: HashMap<String, Task>
  completed_tasks: Array<Task>
  failed_tasks: Array<Task>
  max_pending: Int
}

pub struct NodeCapability {
  node_id: String
  cpu_capacity: Double
  memory_capacity: Double
  battery_level: Double
  current_load: Double
  supported_task_types: Array<TaskType>
  is_available: Bool
}

pub struct TaskScheduler {
  task_queue: TaskQueue
  node_capabilities: HashMap<String, NodeCapability>
  scheduling_strategy: SchedulingStrategy
  task_assignments: HashMap<String, String>
  load_threshold: Double
}

pub enum SchedulingStrategy {
  RoundRobin
  LeastLoaded
  BestFit
  FirstFit
  PriorityBased
  EnergyAware
}

pub struct ScheduleResult {
  task_id: String
  assigned_node: Option<String>
  status: ScheduleStatus
  reason: String
  timestamp: Int64
}

pub enum ScheduleStatus {
  Assigned
  Queued
  Rejected
  Failed
}

pub struct TaskMonitor {
  task_progress: HashMap<String, Double>
  task_start_time: HashMap<String, Int64>
  task_end_time: HashMap<String, Int64>
  heartbeat_interval: Int
}

pub struct CooperativeScheduler {
  local_scheduler: TaskScheduler
  remote_nodes: Array<String>
  cooperation_threshold: Double
  task_redistribution_enabled: Bool
}

pub fn create_task_queue(max_pending: Int) -> TaskQueue {
  {
    pending_tasks: [],
    running_tasks: @hashmap.new(),
    completed_tasks: [],
    failed_tasks: [],
    max_pending: max_pending,
  }
}

pub fn create_node_capability(
  node_id: String,
  cpu_capacity: Double,
  memory_capacity: Double,
  battery_level: Double,
  supported_types: Array<TaskType>
) -> NodeCapability {
  {
    node_id: node_id,
    cpu_capacity: cpu_capacity,
    memory_capacity: memory_capacity,
    battery_level: battery_level,
    current_load: 0.0,
    supported_task_types: supported_types,
    is_available: true,
  }
}

pub fn create_task_scheduler(strategy: SchedulingStrategy, load_threshold: Double) -> TaskScheduler {
  {
    task_queue: create_task_queue(100),
    node_capabilities: @hashmap.new(),
    scheduling_strategy: strategy,
    task_assignments: @hashmap.new(),
    load_threshold: load_threshold,
  }
}

pub fn register_node(mut scheduler: TaskScheduler, capability: NodeCapability) -> TaskScheduler {
  scheduler.node_capabilities.insert(capability.node_id, capability)
  scheduler
}

pub fn submit_task(mut scheduler: TaskScheduler, task: Task) -> (TaskScheduler, ScheduleResult) {
  let result: ScheduleResult = {
    task_id: task.task_id,
    assigned_node: None,
    status: Queued,
    reason: "Task added to pending queue",
    timestamp: task.created_at,
  }
  
  if scheduler.task_queue.pending_tasks.length() >= scheduler.task_queue.max_pending {
    let reject_result: ScheduleResult = {
      task_id: task.task_id,
      assigned_node: None,
      status: Rejected,
      reason: "Task queue is full",
      timestamp: task.created_at,
    }
    (scheduler, reject_result)
  } else {
    scheduler.task_queue.pending_tasks.push(task)
    (scheduler, result)
  }
}

pub fn schedule_pending_tasks(mut scheduler: TaskScheduler, current_time: Int64) -> (TaskScheduler, Array<ScheduleResult>) {
  let mut results: Array<ScheduleResult> = []
  
  let mut i = 0
  while i < scheduler.task_queue.pending_tasks.length() {
    let task = scheduler.task_queue.pending_tasks[i]
    
    let (new_scheduler, result) = assign_task(scheduler, task, current_time)
    scheduler = new_scheduler
    results.push(result)
    
    if result.status == Assigned {
      scheduler.task_queue.pending_tasks.remove_at(i)
    } else {
      i = i + 1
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
    }
    (scheduler, result)
  } else {
    let selected_node = select_node(scheduler, available_nodes, task)
    
    match selected_node {
      None => {
        let result: ScheduleResult = {
          task_id: task.task_id,
          assigned_node: None,
          status: Queued,
          reason: "No suitable node found",
          timestamp: current_time,
        }
        (scheduler, result)
      },
      Some(node_id) => {
        let (mut updated_scheduler, assigned) = assign_to_node(scheduler, task, node_id, current_time)
        if assigned {
          let result: ScheduleResult = {
            task_id: task.task_id,
            assigned_node: Some(node_id),
            status: Assigned,
            reason: "Task assigned to node: " + node_id,
            timestamp: current_time,
          }
          (updated_scheduler, result)
        } else {
          let result: ScheduleResult = {
            task_id: task.task_id,
            assigned_node: None,
            status: Failed,
            reason: "Failed to assign task",
            timestamp: current_time,
          }
          (updated_scheduler, result)
        }
      }
    }
  }
}

fn get_available_nodes(scheduler: TaskScheduler, task_type: TaskType) -> Array<String> {
  let mut result: Array<String> = []
  let node_ids = scheduler.node_capabilities.keys()
  
  for node_id in node_ids {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.is_available && 
           cap.current_load < scheduler.load_threshold &&
           cap.supported_task_types.contains(task_type) {
          result.push(node_id)
        }
      }
    }
  }
  
  result
}

fn select_node(scheduler: TaskScheduler, available_nodes: Array<String>, task: Task) -> Option<String> {
  if available_nodes.length() == 0 {
    None
  } else {
    match scheduler.scheduling_strategy {
      RoundRobin => select_round_robin(available_nodes),
      LeastLoaded => select_least_loaded(scheduler, available_nodes),
      BestFit => select_best_fit(scheduler, available_nodes, task),
      FirstFit => select_first_fit(scheduler, available_nodes),
      PriorityBased => select_priority_based(scheduler, available_nodes, task),
      EnergyAware => select_energy_aware(scheduler, available_nodes)
    }
  }
}

fn select_round_robin(nodes: Array<String>) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    Some(nodes[0])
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
          if cap.current_load < min_load {
            min_load = cap.current_load
            best_node = node_id
          }
        }
      }
    }
    
    Some(best_node)
  }
}

fn select_best_fit(scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let mut best_node = nodes[0]
    let mut best_score = 0.0
    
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

fn select_first_fit(scheduler: TaskScheduler, nodes: Array<String>) -> Option<String> {
  for node_id in nodes {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.current_load < scheduler.load_threshold * 0.8 {
          return Some(node_id)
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

fn select_priority_based(scheduler: TaskScheduler, nodes: Array<String>, task: Task) -> Option<String> {
  if task.priority >= 8 {
    select_least_loaded(scheduler, nodes)
  } else {
    select_round_robin(nodes)
  }
}

fn select_energy_aware(scheduler: TaskScheduler, nodes: Array<String>) -> Option<String> {
  if nodes.length() == 0 {
    None
  } else {
    let mut best_node = nodes[0]
    let mut best_energy = 0.0
    
    for node_id in nodes {
      match scheduler.node_capabilities.get(node_id) {
        None => (),
        Some(cap) => {
          let energy_score = cap.battery_level * (1.0 - cap.current_load)
          if energy_score > best_energy {
            best_energy = energy_score
            best_node = node_id
          }
        }
      }
    }
    
    Some(best_node)
  }
}

fn calculate_node_score(cap: NodeCapability, _task: Task) -> Double {
  let cpu_score = cap.cpu_capacity * (1.0 - cap.current_load)
  let memory_score = cap.memory_capacity
  let battery_score = cap.battery_level
  
  cpu_score * 0.4 + memory_score * 0.3 + battery_score * 0.3
}

fn assign_to_node(mut scheduler: TaskScheduler, mut task: Task, node_id: String, current_time: Int64) -> (TaskScheduler, Bool) {
  match scheduler.node_capabilities.get(node_id) {
    None => (scheduler, false),
    Some(mut cap) => {
      task.status = Running
      task.assigned_node = Some(node_id)
      
      scheduler.task_queue.running_tasks.insert(task.task_id, task)
      scheduler.task_assignments.insert(task.task_id, node_id)
      
      cap.current_load = cap.current_load + 0.1
      scheduler.node_capabilities.insert(node_id, cap)
      
      (scheduler, true)
    }
  }
}

pub fn complete_task(mut scheduler: TaskScheduler, task_id: String, success: Bool, current_time: Int64) -> TaskScheduler {
  match scheduler.task_queue.running_tasks.get(task_id) {
    None => scheduler,
    Some(mut task) => {
      match task.assigned_node {
        None => (),
        Some(node_id) => {
          match scheduler.node_capabilities.get(node_id) {
            None => (),
            Some(mut cap) => {
              cap.current_load = cap.current_load - 0.1
              if cap.current_load < 0.0 {
                cap.current_load = 0.0
              }
              scheduler.node_capabilities.insert(node_id, cap)
            }
          }
        }
      }
      
      if success {
        task.status = Completed
        scheduler.task_queue.completed_tasks.push(task)
      } else {
        task.status = Failed
        scheduler.task_queue.failed_tasks.push(task)
      }
      
      scheduler.task_queue.running_tasks.remove(task_id)
      scheduler
    }
  }
}

pub fn get_task_status(scheduler: TaskScheduler, task_id: String) -> Option<TaskStatus> {
  match scheduler.task_queue.running_tasks.get(task_id) {
    Some(task) => Some(task.status),
    None => {
      let in_completed = scheduler.task_queue.completed_tasks.any(fn(t) {
        t.task_id == task_id
      })
      if in_completed {
        Some(Completed)
      } else {
        let in_failed = scheduler.task_queue.failed_tasks.any(fn(t) {
          t.task_id == task_id
        })
        if in_failed {
          Some(Failed)
        } else {
          let in_pending = scheduler.task_queue.pending_tasks.any(fn(t) {
            t.task_id == task_id
          })
          if in_pending {
            Some(Pending)
          } else {
            None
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

pub fn update_task_progress(mut monitor: TaskMonitor, task_id: String, progress: Double) -> TaskMonitor {
  monitor.task_progress.insert(task_id, progress)
  monitor
}

pub fn complete_task_monitoring(mut monitor: TaskMonitor, task_id: String, end_time: Int64) -> TaskMonitor {
  monitor.task_end_time.insert(task_id, end_time)
  monitor
}

pub fn create_cooperative_scheduler(
  strategy: SchedulingStrategy,
  load_threshold: Double,
  remote_nodes: Array<String>
) -> CooperativeScheduler {
  {
    local_scheduler: create_task_scheduler(strategy, load_threshold),
    remote_nodes: remote_nodes,
    cooperation_threshold: 0.85,
    task_redistribution_enabled: true,
  }
}

pub fn check_needs_cooperation(scheduler: CooperativeScheduler) -> Bool {
  let local_scheduler = scheduler.local_scheduler
  let node_ids = local_scheduler.node_capabilities.keys()
  
  for node_id in node_ids {
    match local_scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.current_load > scheduler.cooperation_threshold {
          return true
        }
      }
    }
  }
  
  local_scheduler.task_queue.pending_tasks.length() > 10
}

pub fn redistribute_tasks(mut scheduler: CooperativeScheduler, current_time: Int64) -> (CooperativeScheduler, Int) {
  if not scheduler.task_redistribution_enabled {
    return (scheduler, 0)
  }
  
  let mut redistributed = 0
  let pending = scheduler.local_scheduler.task_queue.pending_tasks
  
  let mut i = 0
  while i < pending.length() {
    let task = pending[i]
    
    if should_redistribute(scheduler, task) {
      pending.remove_at(i)
      redistributed = redistributed + 1
    } else {
      i = i + 1
    }
  }
  
  (scheduler, redistributed)
}

fn should_redistribute(scheduler: CooperativeScheduler, task: Task) -> Bool {
  if scheduler.remote_nodes.length() == 0 {
    false
  } else {
    task.priority < 5
  }
}

pub fn get_system_load(scheduler: TaskScheduler) -> (Double, Int, Int, Int) {
  let node_ids = scheduler.node_capabilities.keys()
  let mut total_load = 0.0
  let mut active_nodes = 0
  
  for node_id in node_ids {
    match scheduler.node_capabilities.get(node_id) {
      None => (),
      Some(cap) => {
        if cap.is_available {
          total_load = total_load + cap.current_load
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
  priority: Int,
  parameters: HashMap<String, String>,
  created_at: Int64,
  deadline: Option<Int64>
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
  }
}

pub fn get_scheduling_statistics(scheduler: TaskScheduler) -> HashMap<String, Int> {
  let mut stats: HashMap<String, Int> = @hashmap.new()
  
  stats.insert("pending", scheduler.task_queue.pending_tasks.length())
  stats.insert("running", scheduler.task_queue.running_tasks.size())
  stats.insert("completed", scheduler.task_queue.completed_tasks.length())
  stats.insert("failed", scheduler.task_queue.failed_tasks.length())
  
  stats
}
