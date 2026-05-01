pub struct DataCollector {
  sensor_metadata: HashMap<String, SensorMetadata>
  sampling_rate: Int
  buffer_size: Int
  data_buffer: Array<SensorReading>
  current_index: Int
}

pub struct DataCleaner {
  outlier_threshold: Double
  missing_value_strategy: MissingValueStrategy
  interpolation_window: Int
}

pub enum MissingValueStrategy {
  Drop
  ForwardFill
  BackwardFill
  MeanFill
  MedianFill
  LinearInterpolation
}

pub struct FeatureExtractor {
  window_size: Int
  overlap: Double
  features: Array<FeatureType>
}

pub enum FeatureType {
  Mean
  Variance
  StdDev
  Min
  Max
  PeakToPeak
  RMS
  CrestFactor
  Skewness
  Kurtosis
  Energy
  ZeroCrossingRate
}

pub struct DataNormalizer {
  method: NormalizationMethod
  min_val: Double
  max_val: Double
  mean: Double
  std_dev: Double
  is_fitted: Bool
}

pub enum NormalizationMethod {
  MinMax
  ZScore
  Robust
  L2Norm
}

pub fn create_data_collector(sampling_rate: Int, buffer_size: Int) -> DataCollector {
  {
    sensor_metadata: @hashmap.new(),
    sampling_rate: sampling_rate,
    buffer_size: buffer_size,
    data_buffer: [],
    current_index: 0,
  }
}

pub fn register_sensor(mut collector: DataCollector, metadata: SensorMetadata) -> DataCollector {
  collector.sensor_metadata.insert(metadata.id, metadata)
  collector
}

pub fn collect_reading(mut collector: DataCollector, reading: SensorReading) -> DataCollector {
  if collector.data_buffer.length() >= collector.buffer_size {
    collector.data_buffer.remove_at(0)
  }
  collector.data_buffer.push(reading)
  collector
}

pub fn get_latest_readings(collector: DataCollector, n: Int) -> Array<SensorReading> {
  let start = if collector.data_buffer.length() > n {
    collector.data_buffer.length() - n
  } else {
    0
  }
  
  let mut result: Array<SensorReading> = []
  for i = start; i < collector.data_buffer.length(); i = i + 1 {
    result.push(collector.data_buffer[i])
  }
  result
}

pub fn get_readings_by_sensor(collector: DataCollector, sensor_id: String) -> Array<SensorReading> {
  let mut result: Array<SensorReading> = []
  for reading in collector.data_buffer {
    if reading.sensor_id == sensor_id {
      result.push(reading)
    }
  }
  result
}

pub fn create_data_cleaner(outlier_threshold: Double, strategy: MissingValueStrategy) -> DataCleaner {
  {
    outlier_threshold: outlier_threshold,
    missing_value_strategy: strategy,
    interpolation_window: 5,
  }
}

pub fn is_valid_reading(reading: SensorReading, min_quality: Double) -> Bool {
  reading.quality >= min_quality
}

pub fn remove_outliers(data: Array<SensorReading>, threshold: Double) -> Array<SensorReading> {
  if data.length() < 3 {
    return data
  }
  
  let values = data.map(fn(r) { r.value })
  let (q1, q3) = calculate_quartiles(values)
  let iqr = q3 - q1
  let lower_bound = q1 - threshold * iqr
  let upper_bound = q3 + threshold * iqr
  
  let mut result: Array<SensorReading> = []
  for reading in data {
    if reading.value >= lower_bound && reading.value <= upper_bound {
      result.push(reading)
    }
  }
  result
}

fn calculate_quartiles(values: Array<Double>) -> (Double, Double) {
  if values.length() == 0 {
    return (0.0, 0.0)
  }
  
  let sorted = sort_array(values)
  let n = sorted.length()
  
  let q1_index = (n * 25) / 100
  let q3_index = (n * 75) / 100
  
  let q1 = sorted[q1_index]
  let q3 = sorted[q3_index]
  
  (q1, q3)
}

fn sort_array(mut arr: Array<Double>) -> Array<Double> {
  for i = 0; i < arr.length(); i = i + 1 {
    for j = 0; j < arr.length() - i - 1; j = j + 1 {
      if arr[j] > arr[j + 1] {
        let temp = arr[j]
        arr[j] = arr[j + 1]
        arr[j + 1] = temp
      }
    }
  }
  arr
}

pub fn fill_missing_values(data: Array<Option<SensorReading>>, strategy: MissingValueStrategy) -> Array<SensorReading> {
  if data.length() == 0 {
    return []
  }
  
  match strategy {
    Drop => {
      let mut result: Array<SensorReading> = []
      for opt in data {
        match opt {
          None => (),
          Some(r) => result.push(r)
        }
      }
      result
    },
    ForwardFill => forward_fill(data),
    BackwardFill => backward_fill(data),
    MeanFill => mean_fill(data),
    MedianFill => median_fill(data),
    LinearInterpolation => linear_interpolate(data)
  }
}

fn forward_fill(data: Array<Option<SensorReading>>) -> Array<SensorReading> {
  let mut result: Array<SensorReading> = []
  let mut last_valid: Option<SensorReading> = None
  
  for opt in data {
    match opt {
      None => {
        match last_valid {
          None => (),
          Some(r) => result.push(r)
        }
      },
      Some(r) => {
        result.push(r)
        last_valid = Some(r)
      }
    }
  }
  result
}

fn backward_fill(data: Array<Option<SensorReading>>) -> Array<SensorReading> {
  let mut result: Array<SensorReading> = []
  let mut next_valid: Option<SensorReading> = None
  
  for i = data.length() - 1; i >= 0; i = i - 1 {
    match data[i] {
      None => {
        match next_valid {
          None => (),
          Some(r) => result.push(r)
        }
      },
      Some(r) => {
        result.push(r)
        next_valid = Some(r)
      }
    }
  }
  
  reverse_array(result)
}

fn reverse_array(mut arr: Array<SensorReading>) -> Array<SensorReading> {
  for i = 0; i < arr.length() / 2; i = i + 1 {
    let j = arr.length() - 1 - i
    let temp = arr[i]
    arr[i] = arr[j]
    arr[j] = temp
  }
  arr
}

fn mean_fill(data: Array<Option<SensorReading>>) -> Array<SensorReading> {
  let mut valid_values: Array<Double> = []
  let mut valid_readings: Array<SensorReading> = []
  
  for opt in data {
    match opt {
      None => (),
      Some(r) => {
        valid_values.push(r.value)
        valid_readings.push(r)
      }
    }
  }
  
  if valid_values.length() == 0 {
    return []
  }
  
  let mean_value = calculate_mean(valid_values)
  
  let mut result: Array<SensorReading> = []
  for opt in data {
    match opt {
      None => {
        if valid_readings.length() > 0 {
          let template = valid_readings[0]
          let filled = {
            timestamp: template.timestamp,
            sensor_id: template.sensor_id,
            sensor_type: template.sensor_type,
            value: mean_value,
            raw_value: template.raw_value,
            quality: 0.5,
          }
          result.push(filled)
        }
      },
      Some(r) => result.push(r)
    }
  }
  result
}

fn median_fill(data: Array<Option<SensorReading>>) -> Array<SensorReading> {
  let mut valid_values: Array<Double> = []
  let mut valid_readings: Array<SensorReading> = []
  
  for opt in data {
    match opt {
      None => (),
      Some(r) => {
        valid_values.push(r.value)
        valid_readings.push(r)
      }
    }
  }
  
  if valid_values.length() == 0 {
    return []
  }
  
  let median_value = calculate_median(valid_values)
  
  let mut result: Array<SensorReading> = []
  for opt in data {
    match opt {
      None => {
        if valid_readings.length() > 0 {
          let template = valid_readings[0]
          let filled = {
            timestamp: template.timestamp,
            sensor_id: template.sensor_id,
            sensor_type: template.sensor_type,
            value: median_value,
            raw_value: template.raw_value,
            quality: 0.5,
          }
          result.push(filled)
        }
      },
      Some(r) => result.push(r)
    }
  }
  result
}

fn linear_interpolate(data: Array<Option<SensorReading>>) -> Array<SensorReading> {
  let mut result: Array<SensorReading> = []
  let n = data.length()
  
  for i = 0; i < n; i = i + 1 {
    match data[i] {
      Some(r) => result.push(r),
      None => {
        let (left_idx, left_val) = find_prev_valid(data, i)
        let (right_idx, right_val) = find_next_valid(data, i)
        
        if left_idx >= 0 && right_idx < n {
          let ratio = (i - left_idx).to_double() / (right_idx - left_idx).to_double()
          let interpolated_val = left_val + ratio * (right_val - left_val)
          
          match data[left_idx] {
            None => (),
            Some(template) => {
              let filled = {
                timestamp: template.timestamp + (i - left_idx) * 1000,
                sensor_id: template.sensor_id,
                sensor_type: template.sensor_type,
                value: interpolated_val,
                raw_value: template.raw_value,
                quality: 0.7,
              }
              result.push(filled)
            }
          }
        } else if left_idx >= 0 {
          match data[left_idx] {
            None => (),
            Some(r) => result.push(r)
          }
        } else if right_idx < n {
          match data[right_idx] {
            None => (),
            Some(r) => result.push(r)
          }
        }
      }
    }
  }
  result
}

fn find_prev_valid(data: Array<Option<SensorReading>>, start: Int) -> (Int, Double) {
  for i = start - 1; i >= 0; i = i - 1 {
    match data[i] {
      None => (),
      Some(r) => return (i, r.value)
    }
  }
  (-1, 0.0)
}

fn find_next_valid(data: Array<Option<SensorReading>>, start: Int) -> (Int, Double) {
  for i = start + 1; i < data.length(); i = i + 1 {
    match data[i] {
      None => (),
      Some(r) => return (i, r.value)
    }
  }
  (data.length(), 0.0)
}

pub fn create_feature_extractor(window_size: Int, overlap: Double) -> FeatureExtractor {
  {
    window_size: window_size,
    overlap: overlap,
    features: [Mean, Variance, StdDev, Min, Max, RMS, PeakToPeak],
  }
}

pub fn extract_features(extractor: FeatureExtractor, data: Array<SensorReading>) -> Array<(FeatureType, Double)> {
  if data.length() == 0 {
    return []
  }
  
  let values = data.map(fn(r) { r.value })
  let mut result: Array<(FeatureType, Double)> = []
  
  for feature_type in extractor.features {
    let value = calculate_feature(feature_type, values)
    result.push((feature_type, value))
  }
  
  result
}

fn calculate_feature(feature_type: FeatureType, values: Array<Double>) -> Double {
  if values.length() == 0 {
    return 0.0
  }
  
  match feature_type {
    Mean => calculate_mean(values),
    Variance => calculate_variance(values),
    StdDev => calculate_std_dev(values),
    Min => find_min(values),
    Max => find_max(values),
    PeakToPeak => find_max(values) - find_min(values),
    RMS => calculate_rms(values),
    CrestFactor => {
      let rms = calculate_rms(values)
      if rms == 0.0 {
        0.0
      } else {
        @math.abs(find_max(values)) / rms
      }
    },
    Skewness => calculate_skewness(values),
    Kurtosis => calculate_kurtosis(values),
    Energy => calculate_energy(values),
    ZeroCrossingRate => calculate_zero_crossing_rate(values)
  }
}

pub fn calculate_mean(values: Array<Double>) -> Double {
  if values.length() == 0 {
    return 0.0
  }
  
  let mut sum = 0.0
  for v in values {
    sum = sum + v
  }
  sum / values.length().to_double()
}

pub fn calculate_variance(values: Array<Double>) -> Double {
  if values.length() < 2 {
    return 0.0
  }
  
  let mean = calculate_mean(values)
  let mut sum_sq = 0.0
  
  for v in values {
    let diff = v - mean
    sum_sq = sum_sq + diff * diff
  }
  
  sum_sq / values.length().to_double()
}

pub fn calculate_std_dev(values: Array<Double>) -> Double {
  @math.sqrt(calculate_variance(values))
}

pub fn find_min(values: Array<Double>) -> Double {
  if values.length() == 0 {
    return 0.0
  }
  
  let mut min_val = values[0]
  for v in values {
    if v < min_val {
      min_val = v
    }
  }
  min_val
}

pub fn find_max(values: Array<Double>) -> Double {
  if values.length() == 0 {
    return 0.0
  }
  
  let mut max_val = values[0]
  for v in values {
    if v > max_val {
      max_val = v
    }
  }
  max_val
}

pub fn calculate_rms(values: Array<Double>) -> Double {
  if values.length() == 0 {
    return 0.0
  }
  
  let mut sum_sq = 0.0
  for v in values {
    sum_sq = sum_sq + v * v
  }
  
  @math.sqrt(sum_sq / values.length().to_double())
}

pub fn calculate_median(values: Array<Double>) -> Double {
  if values.length() == 0 {
    return 0.0
  }
  
  let sorted = sort_array(values)
  let n = sorted.length()
  
  if n % 2 == 0 {
    let mid = n / 2
    (sorted[mid - 1] + sorted[mid]) / 2.0
  } else {
    sorted[n / 2]
  }
}

fn calculate_skewness(values: Array<Double>) -> Double {
  if values.length() < 3 {
    return 0.0
  }
  
  let mean = calculate_mean(values)
  let std = calculate_std_dev(values)
  
  if std == 0.0 {
    return 0.0
  }
  
  let mut sum = 0.0
  for v in values {
    let diff = (v - mean) / std
    sum = sum + diff * diff * diff
  }
  
  sum / values.length().to_double()
}

fn calculate_kurtosis(values: Array<Double>) -> Double {
  if values.length() < 4 {
    return 0.0
  }
  
  let mean = calculate_mean(values)
  let std = calculate_std_dev(values)
  
  if std == 0.0 {
    return 0.0
  }
  
  let mut sum = 0.0
  for v in values {
    let diff = (v - mean) / std
    sum = sum + diff * diff * diff * diff
  }
  
  sum / values.length().to_double() - 3.0
}

fn calculate_energy(values: Array<Double>) -> Double {
  let mut sum = 0.0
  for v in values {
    sum = sum + v * v
  }
  sum
}

fn calculate_zero_crossing_rate(values: Array<Double>) -> Double {
  if values.length() < 2 {
    return 0.0
  }
  
  let mut crossings = 0
  for i = 1; i < values.length(); i = i + 1 {
    if (values[i - 1] >= 0.0 && values[i] < 0.0) ||
       (values[i - 1] < 0.0 && values[i] >= 0.0) {
      crossings = crossings + 1
    }
  }
  
  crossings.to_double() / (values.length() - 1).to_double()
}

pub fn create_data_normalizer(method: NormalizationMethod) -> DataNormalizer {
  {
    method: method,
    min_val: 0.0,
    max_val: 1.0,
    mean: 0.0,
    std_dev: 1.0,
    is_fitted: false,
  }
}

pub fn fit_normalizer(mut normalizer: DataNormalizer, data: Array<Double>) -> DataNormalizer {
  if data.length() == 0 {
    return normalizer
  }
  
  match normalizer.method {
    MinMax => {
      normalizer.min_val = find_min(data)
      normalizer.max_val = find_max(data)
    },
    ZScore => {
      normalizer.mean = calculate_mean(data)
      normalizer.std_dev = calculate_std_dev(data)
    },
    Robust => {
      let sorted = sort_array(data)
      let n = sorted.length()
      normalizer.mean = sorted[n / 2]
      let q1 = sorted[n / 4]
      let q3 = sorted[3 * n / 4]
      normalizer.std_dev = q3 - q1
    },
    L2Norm => {
      let mut sum_sq = 0.0
      for v in data {
        sum_sq = sum_sq + v * v
      }
      normalizer.std_dev = @math.sqrt(sum_sq)
    }
  }
  
  normalizer.is_fitted = true
  normalizer
}

pub fn normalize_value(normalizer: DataNormalizer, value: Double) -> Double {
  if not normalizer.is_fitted {
    return value
  }
  
  match normalizer.method {
    MinMax => {
      let range = normalizer.max_val - normalizer.min_val
      if range == 0.0 {
        0.5
      } else {
        (value - normalizer.min_val) / range
      }
    },
    ZScore => {
      if normalizer.std_dev == 0.0 {
        0.0
      } else {
        (value - normalizer.mean) / normalizer.std_dev
      }
    },
    Robust => {
      if normalizer.std_dev == 0.0 {
        0.0
      } else {
        (value - normalizer.mean) / normalizer.std_dev
      }
    },
    L2Norm => {
      if normalizer.std_dev == 0.0 {
        0.0
      } else {
        value / normalizer.std_dev
      }
    }
  }
}

pub fn denormalize_value(normalizer: DataNormalizer, normalized_value: Double) -> Double {
  if not normalizer.is_fitted {
    return normalized_value
  }
  
  match normalizer.method {
    MinMax => {
      let range = normalizer.max_val - normalizer.min_val
      normalized_value * range + normalizer.min_val
    },
    ZScore => {
      normalized_value * normalizer.std_dev + normalizer.mean
    },
    Robust => {
      normalized_value * normalizer.std_dev + normalizer.mean
    },
    L2Norm => {
      normalized_value * normalizer.std_dev
    }
  }
}
