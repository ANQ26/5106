pub struct AnomalyDetector {
  method: AnomalyDetectionMethod
  threshold: Double
  sensitivity: Double
  history: Array<Double>
  history_size: Int
  is_trained: Bool
}

pub enum AnomalyDetectionMethod {
  ZScore
  IQR
  EWMA
  IsolationForest
  SlidingWindow
  Threshold
  Hybrid
}

pub struct AnomalyResult {
  is_anomaly: Bool
  anomaly_score: Double
  severity: AlertSeverity
  explanation: String
  timestamp: Int64
}

pub struct EWMAState {
  current_ewma: Double
  current_variance: Double
  alpha: Double
  beta: Double
  is_initialized: Bool
} derive(Debug)

pub struct IsolationTree {
  left: Option<IsolationTree>
  right: Option<IsolationTree>
  split_feature: Int
  split_value: Double
  is_leaf: Bool
  depth: Int
}

pub struct SlidingWindowDetector {
  window_size: Int
  window: Array<Double>
  mean_history: Array<Double>
  std_history: Array<Double>
}

pub fn create_anomaly_detector(method: AnomalyDetectionMethod, threshold: Double, history_size: Int) -> AnomalyDetector {
  {
    method: method,
    threshold: threshold,
    sensitivity: 1.0,
    history: [],
    history_size: history_size,
    is_trained: false,
  }
}

pub fn train_detector(mut detector: AnomalyDetector, data: Array<Double>) -> AnomalyDetector {
  if data.length() == 0 {
    return detector
  }
  
  for value in data {
    if detector.history.length() >= detector.history_size {
      detector.history.remove_at(0)
    }
    detector.history.push(value)
  }
  
  detector.is_trained = true
  detector
}

pub fn detect_anomaly(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  if not detector.is_trained || detector.history.length() < 3 {
    return {
      is_anomaly: false,
      anomaly_score: 0.0,
      severity: Info,
      explanation: "Insufficient history data",
      timestamp: timestamp,
    }
  }
  
  match detector.method {
    ZScore => detect_zscore(detector, value, timestamp),
    IQR => detect_iqr(detector, value, timestamp),
    EWMA => detect_ewma(detector, value, timestamp),
    IsolationForest => detect_isolation_forest(detector, value, timestamp),
    SlidingWindow => detect_sliding_window(detector, value, timestamp),
    Threshold => detect_threshold(detector, value, timestamp),
    Hybrid => detect_hybrid(detector, value, timestamp)
  }
}

fn detect_zscore(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let mean = calculate_mean(detector.history)
  let std_dev = calculate_std_dev(detector.history)
  
  let z_score = if std_dev == 0.0 {
    0.0
  } else {
    (value - mean) / std_dev
  }
  
  let abs_z = @math.abs(z_score)
  let anomaly_score = abs_z * detector.sensitivity
  
  let is_anomaly = abs_z > detector.threshold
  
  let severity = if abs_z > 5.0 {
    Emergency
  } else if abs_z > 4.0 {
    Critical
  } else if abs_z > 3.0 {
    Warning
  } else {
    Info
  }
  
  let explanation = "Z-score: " + z_score.to_string() + 
                    ", Threshold: " + detector.threshold.to_string()
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: anomaly_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

fn detect_iqr(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let sorted = sort_array(detector.history)
  let n = sorted.length()
  
  let q1_index = (n * 25) / 100
  let q3_index = (n * 75) / 100
  
  let q1 = sorted[q1_index]
  let q3 = sorted[q3_index]
  let iqr = q3 - q1
  
  let lower_bound = q1 - detector.threshold * iqr
  let upper_bound = q3 + detector.threshold * iqr
  
  let is_anomaly = value < lower_bound || value > upper_bound
  
  let anomaly_score = if is_anomaly {
    if value < lower_bound {
      (lower_bound - value) / (iqr + 1.0) * detector.sensitivity
    } else {
      (value - upper_bound) / (iqr + 1.0) * detector.sensitivity
    }
  } else {
    0.0
  }
  
  let severity = if anomaly_score > 3.0 {
    Emergency
  } else if anomaly_score > 2.0 {
    Critical
  } else if anomaly_score > 1.0 {
    Warning
  } else if is_anomaly {
    Warning
  } else {
    Info
  }
  
  let explanation = "IQR: " + iqr.to_string() + 
                    ", Bounds: [" + lower_bound.to_string() + ", " + upper_bound.to_string() + "]"
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: anomaly_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

fn detect_ewma(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let alpha = 0.3
  let mut ewma = 0.0
  let mut variance = 0.0
  
  if detector.history.length() > 0 {
    ewma = detector.history[0]
    for i = 1; i < detector.history.length(); i = i + 1 {
      ewma = alpha * detector.history[i] + (1.0 - alpha) * ewma
    }
    
    let mut sum_var = 0.0
    for i = 0; i < detector.history.length(); i = i + 1 {
      let diff = detector.history[i] - ewma
      sum_var = sum_var + diff * diff
    }
    variance = sum_var / detector.history.length().to_double()
  }
  
  let std_dev = @math.sqrt(variance)
  let upper_bound = ewma + detector.threshold * std_dev
  let lower_bound = ewma - detector.threshold * std_dev
  
  let is_anomaly = value < lower_bound || value > upper_bound
  
  let anomaly_score = if std_dev == 0.0 {
    0.0
  } else if is_anomaly {
    @math.abs(value - ewma) / std_dev * detector.sensitivity
  } else {
    0.0
  }
  
  let severity = if anomaly_score > 4.0 {
    Emergency
  } else if anomaly_score > 3.0 {
    Critical
  } else if anomaly_score > 2.0 {
    Warning
  } else if is_anomaly {
    Warning
  } else {
    Info
  }
  
  let explanation = "EWMA: " + ewma.to_string() + 
                    ", StdDev: " + std_dev.to_string()
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: anomaly_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

fn detect_isolation_forest(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let data = detector.history
  let n = data.length()
  
  if n < 4 {
    return {
      is_anomaly: false,
      anomaly_score: 0.0,
      severity: Info,
      explanation: "Insufficient data for isolation forest",
      timestamp: timestamp,
    }
  }
  
  let avg_depth = calculate_average_path_length(data, value)
  
  let c_n = 2.0 * (@math.log(n.to_double() - 1.0) + 0.5772156649) - 
             2.0 * (n.to_double() - 1.0) / n.to_double()
  
  let anomaly_score = if c_n == 0.0 {
    0.0
  } else {
    @math.pow(2.0, -avg_depth / c_n) * detector.sensitivity
  }
  
  let is_anomaly = anomaly_score > detector.threshold
  
  let severity = if anomaly_score > 0.8 {
    Emergency
  } else if anomaly_score > 0.6 {
    Critical
  } else if anomaly_score > 0.4 {
    Warning
  } else if is_anomaly {
    Warning
  } else {
    Info
  }
  
  let explanation = "Isolation score: " + anomaly_score.to_string() + 
                    ", Threshold: " + detector.threshold.to_string()
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: anomaly_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

fn calculate_average_path_length(data: Array<Double>, value: Double) -> Double {
  let n = data.length()
  let mut total_depth = 0
  let num_trees = 5
  
  for _ = 0; _ < num_trees; _ = _ + 1 {
    let depth = simulate_isolation(data, value, 0)
    total_depth = total_depth + depth
  }
  
  total_depth.to_double() / num_trees.to_double()
}

fn simulate_isolation(data: Array<Double>, value: Double, current_depth: Int) -> Int {
  if data.length() <= 1 || current_depth > 20 {
    return current_depth
  }
  
  let min_val = find_min(data)
  let max_val = find_max(data)
  
  if min_val == max_val {
    return current_depth
  }
  
  let split_value = min_val + (max_val - min_val) * 0.5
  
  if value <= split_value {
    let mut left_data: Array<Double> = []
    for d in data {
      if d <= split_value {
        left_data.push(d)
      }
    }
    simulate_isolation(left_data, value, current_depth + 1)
  } else {
    let mut right_data: Array<Double> = []
    for d in data {
      if d > split_value {
        right_data.push(d)
      }
    }
    simulate_isolation(right_data, value, current_depth + 1)
  }
}

fn detect_sliding_window(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let window_size = if detector.history.length() > 10 {
    10
  } else {
    detector.history.length()
  }
  
  if window_size < 3 {
    return {
      is_anomaly: false,
      anomaly_score: 0.0,
      severity: Info,
      explanation: "Insufficient window data",
      timestamp: timestamp,
    }
  }
  
  let start = detector.history.length() - window_size
  let mut window_data: Array<Double> = []
  for i = start; i < detector.history.length(); i = i + 1 {
    window_data.push(detector.history[i])
  }
  
  let window_mean = calculate_mean(window_data)
  let window_std = calculate_std_dev(window_data)
  
  let historical_mean = calculate_mean(detector.history)
  let historical_std = calculate_std_dev(detector.history)
  
  let mean_diff = @math.abs(window_mean - historical_mean)
  let std_ratio = if historical_std == 0.0 {
    1.0
  } else {
    window_std / historical_std
  }
  
  let combined_score = (mean_diff / (historical_std + 1.0)) + @math.abs(std_ratio - 1.0)
  let anomaly_score = combined_score * detector.sensitivity
  
  let is_anomaly = anomaly_score > detector.threshold
  
  let severity = if anomaly_score > 4.0 {
    Emergency
  } else if anomaly_score > 3.0 {
    Critical
  } else if anomaly_score > 2.0 {
    Warning
  } else if is_anomaly {
    Warning
  } else {
    Info
  }
  
  let explanation = "Window mean: " + window_mean.to_string() + 
                    ", Historical mean: " + historical_mean.to_string()
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: anomaly_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

fn detect_threshold(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let min_val = find_min(detector.history)
  let max_val = find_max(detector.history)
  let range = max_val - min_val
  
  let lower_threshold = min_val - detector.threshold * range
  let upper_threshold = max_val + detector.threshold * range
  
  let is_anomaly = value < lower_threshold || value > upper_threshold
  
  let anomaly_score = if range == 0.0 {
    0.0
  } else if is_anomaly {
    if value < lower_threshold {
      (lower_threshold - value) / range * detector.sensitivity
    } else {
      (value - upper_threshold) / range * detector.sensitivity
    }
  } else {
    0.0
  }
  
  let severity = if anomaly_score > 2.0 {
    Emergency
  } else if anomaly_score > 1.0 {
    Critical
  } else if is_anomaly {
    Warning
  } else {
    Info
  }
  
  let explanation = "Thresholds: [" + lower_threshold.to_string() + ", " + upper_threshold.to_string() + "]"
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: anomaly_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

fn detect_hybrid(detector: AnomalyDetector, value: Double, timestamp: Int64) -> AnomalyResult {
  let zscore_result = detect_zscore(detector, value, timestamp)
  let iqr_result = detect_iqr(detector, value, timestamp)
  let ewma_result = detect_ewma(detector, value, timestamp)
  
  let vote_count = (if zscore_result.is_anomaly { 1 } else { 0 }) +
                   (if iqr_result.is_anomaly { 1 } else { 0 }) +
                   (if ewma_result.is_anomaly { 1 } else { 0 })
  
  let avg_score = (zscore_result.anomaly_score + iqr_result.anomaly_score + ewma_result.anomaly_score) / 3.0
  
  let is_anomaly = vote_count >= 2
  
  let max_severity = if zscore_result.severity >= iqr_result.severity {
    if zscore_result.severity >= ewma_result.severity {
      zscore_result.severity
    } else {
      ewma_result.severity
    }
  } else {
    if iqr_result.severity >= ewma_result.severity {
      iqr_result.severity
    } else {
      ewma_result.severity
    }
  }
  
  let severity = if is_anomaly {
    max_severity
  } else {
    Info
  }
  
  let explanation = "Hybrid vote: " + vote_count.to_string() + "/3, Avg score: " + avg_score.to_string()
  
  {
    is_anomaly: is_anomaly,
    anomaly_score: avg_score,
    severity: severity,
    explanation: explanation,
    timestamp: timestamp,
  }
}

pub fn update_detector_history(mut detector: AnomalyDetector, value: Double) -> AnomalyDetector {
  if detector.history.length() >= detector.history_size {
    detector.history.remove_at(0)
  }
  detector.history.push(value)
  detector
}

pub fn create_ewma_state(alpha: Double, beta: Double) -> EWMAState {
  {
    current_ewma: 0.0,
    current_variance: 0.0,
    alpha: alpha,
    beta: beta,
    is_initialized: false,
  }
}

pub fn update_ewma(mut state: EWMAState, value: Double) -> EWMAState {
  if not state.is_initialized {
    state.current_ewma = value
    state.current_variance = 0.0
    state.is_initialized = true
  } else {
    let new_ewma = state.alpha * value + (1.0 - state.alpha) * state.current_ewma
    let residual = value - state.current_ewma
    let new_variance = state.beta * (residual * residual) + (1.0 - state.beta) * state.current_variance
    
    state.current_ewma = new_ewma
    state.current_variance = new_variance
  }
  
  state
}

pub fn is_ewma_anomaly(state: EWMAState, value: Double, threshold: Double) -> Bool {
  if not state.is_initialized {
    return false
  }
  
  let std_dev = @math.sqrt(state.current_variance)
  if std_dev == 0.0 {
    return value != state.current_ewma
  }
  
  let upper_bound = state.current_ewma + threshold * std_dev
  let lower_bound = state.current_ewma - threshold * std_dev
  
  value < lower_bound || value > upper_bound
}

pub fn batch_anomaly_detection(detector: AnomalyDetector, data: Array<Double>) -> Array<AnomalyResult> {
  let mut results: Array<AnomalyResult> = []
  let mut temp_detector = detector
  
  for i = 0; i < data.length(); i = i + 1 {
    let value = data[i]
    let result = detect_anomaly(temp_detector, value, Int64::from(i * 1000))
    results.push(result)
    temp_detector = update_detector_history(temp_detector, value)
  }
  
  results
}

pub fn aggregate_anomaly_results(results: Array<AnomalyResult>) -> (Int, Double, AlertSeverity) {
  let mut anomaly_count = 0
  let mut total_score = 0.0
  let mut max_severity: AlertSeverity = Info
  
  for result in results {
    if result.is_anomaly {
      anomaly_count = anomaly_count + 1
      total_score = total_score + result.anomaly_score
      
      if result.severity > max_severity {
        max_severity = result.severity
      }
    }
  }
  
  let avg_score = if anomaly_count > 0 {
    total_score / anomaly_count.to_double()
  } else {
    0.0
  }
  
  (anomaly_count, avg_score, max_severity)
}
