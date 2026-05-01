pub struct DecisionNode {
  feature_index: Int
  threshold: Double
  left: Option<DecisionNode>
  right: Option<DecisionNode>
  is_leaf: Bool
  class_value: Option<Double>
} derive(Debug)

pub struct DecisionTree {
  root: Option<DecisionNode>
  max_depth: Int
  min_samples_split: Int
  num_features: Int
} derive(Debug)

pub struct Rule {
  condition: (String, Double) -> Bool
  threshold: Double
  feature_name: String
  result: String
}

pub struct RuleEngine {
  rules: Array<Rule>
  default_result: String
}

pub struct StatisticalModel {
  mean: Double
  std_dev: Double
  min_val: Double
  max_val: Double
  is_fitted: Bool
} derive(Debug)

pub struct LightweightInferenceEngine {
  decision_tree: Option<DecisionTree>
  rule_engine: Option<RuleEngine>
  statistical_model: StatisticalModel
  model_type: InferenceModelType
}

pub enum InferenceModelType {
  DecisionTreeOnly
  RuleEngineOnly
  StatisticalOnly
  Hybrid
}

pub fn create_decision_node(feature_index: Int, threshold: Double) -> DecisionNode {
  {
    feature_index: feature_index,
    threshold: threshold,
    left: None,
    right: None,
    is_leaf: false,
    class_value: None,
  }
}

pub fn create_leaf_node(class_value: Double) -> DecisionNode {
  {
    feature_index: 0,
    threshold: 0.0,
    left: None,
    right: None,
    is_leaf: true,
    class_value: Some(class_value),
  }
}

pub fn create_decision_tree(max_depth: Int, min_samples_split: Int) -> DecisionTree {
  {
    root: None,
    max_depth: max_depth,
    min_samples_split: min_samples_split,
    num_features: 0,
  }
}

pub fn train_simple_decision_tree(mut tree: DecisionTree, features: Array<Array<Double>>, labels: Array<Double>) -> DecisionTree {
  if features.length() == 0 || labels.length() == 0 {
    return tree
  }
  
  let num_features = features[0].length()
  tree.num_features = num_features
  
  let root = build_tree(features, labels, 0, tree.max_depth, tree.min_samples_split)
  tree.root = Some(root)
  
  tree
}

fn build_tree(features: Array<Array<Double>>, labels: Array<Double>, depth: Int, max_depth: Int, min_samples_split: Int) -> DecisionNode {
  let n_samples = features.length()
  
  if depth >= max_depth || n_samples < min_samples_split || is_pure(labels) {
    let leaf_value = calculate_leaf_value(labels)
    return create_leaf_node(leaf_value)
  }
  
  let (best_feature, best_threshold, best_gain) = find_best_split(features, labels)
  
  if best_gain <= 0.0 {
    let leaf_value = calculate_leaf_value(labels)
    return create_leaf_node(leaf_value)
  }
  
  let (left_features, left_labels, right_features, right_labels) = split_dataset(features, labels, best_feature, best_threshold)
  
  let mut node = create_decision_node(best_feature, best_threshold)
  
  if left_features.length() > 0 {
    node.left = Some(build_tree(left_features, left_labels, depth + 1, max_depth, min_samples_split))
  }
  
  if right_features.length() > 0 {
    node.right = Some(build_tree(right_features, right_labels, depth + 1, max_depth, min_samples_split))
  }
  
  node
}

fn is_pure(labels: Array<Double>) -> Bool {
  if labels.length() == 0 {
    return true
  }
  
  let first = labels[0]
  for i = 1; i < labels.length(); i = i + 1 {
    if labels[i] != first {
      return false
    }
  }
  true
}

fn calculate_leaf_value(labels: Array<Double>) -> Double {
  if labels.length() == 0 {
    return 0.0
  }
  
  let mut sum = 0.0
  for i = 0; i < labels.length(); i = i + 1 {
    sum = sum + labels[i]
  }
  sum / labels.length().to_double()
}

fn find_best_split(features: Array<Array<Double>>, labels: Array<Double>) -> (Int, Double, Double) {
  if features.length() == 0 {
    return (0, 0.0, 0.0)
  }
  
  let num_features = features[0].length()
  let mut best_gain = -1.0
  let mut best_feature = 0
  let mut best_threshold = 0.0
  
  for feature_idx = 0; feature_idx < num_features; feature_idx = feature_idx + 1 {
    let thresholds = get_unique_thresholds(features, feature_idx)
    
    for threshold in thresholds {
      let gain = calculate_information_gain(features, labels, feature_idx, threshold)
      
      if gain > best_gain {
        best_gain = gain
        best_feature = feature_idx
        best_threshold = threshold
      }
    }
  }
  
  (best_feature, best_threshold, best_gain)
}

fn get_unique_thresholds(features: Array<Array<Double>>, feature_idx: Int) -> Array<Double> {
  let mut thresholds: Array<Double> = []
  
  for i = 0; i < features.length(); i = i + 1 {
    let val = features[i][feature_idx]
    if not thresholds.contains(val) {
      thresholds.push(val)
    }
  }
  
  thresholds
}

fn calculate_information_gain(features: Array<Array<Double>>, labels: Array<Double>>, feature_idx: Int, threshold: Double) -> Double {
  let parent_entropy = calculate_entropy(labels)
  
  let (_, left_labels, _, right_labels) = split_dataset(features, labels, feature_idx, threshold)
  
  if left_labels.length() == 0 || right_labels.length() == 0 {
    return 0.0
  }
  
  let n = labels.length().to_double()
  let n_left = left_labels.length().to_double()
  let n_right = right_labels.length().to_double()
  
  let left_entropy = calculate_entropy(left_labels)
  let right_entropy = calculate_entropy(right_labels)
  
  let weighted_entropy = (n_left / n) * left_entropy + (n_right / n) * right_entropy
  
  parent_entropy - weighted_entropy
}

fn calculate_entropy(labels: Array<Double>) -> Double {
  if labels.length() == 0 {
    return 0.0
  }
  
  let n = labels.length().to_double()
  let mut entropy = 0.0
  
  let unique_labels = get_unique_values(labels)
  
  for label in unique_labels {
    let mut count = 0
    for i = 0; i < labels.length(); i = i + 1 {
      if labels[i] == label {
        count = count + 1
      }
    }
    
    let p = count.to_double() / n
    if p > 0.0 {
      entropy = entropy - p * @math.log2(p)
    }
  }
  
  entropy
}

fn get_unique_values(arr: Array<Double>) -> Array<Double> {
  let mut unique: Array<Double> = []
  
  for i = 0; i < arr.length(); i = i + 1 {
    let val = arr[i]
    if not unique.contains(val) {
      unique.push(val)
    }
  }
  
  unique
}

fn split_dataset(features: Array<Array<Double>>, labels: Array<Double>, feature_idx: Int, threshold: Double) -> (Array<Array<Double>>, Array<Double>, Array<Array<Double>>, Array<Double>) {
  let mut left_features: Array<Array<Double>> = []
  let mut left_labels: Array<Double> = []
  let mut right_features: Array<Array<Double>> = []
  let mut right_labels: Array<Double> = []
  
  for i = 0; i < features.length(); i = i + 1 {
    let feature = features[i]
    let label = labels[i]
    
    if feature[feature_idx] <= threshold {
      left_features.push(feature)
      left_labels.push(label)
    } else {
      right_features.push(feature)
      right_labels.push(label)
    }
  }
  
  (left_features, left_labels, right_features, right_labels)
}

pub fn predict_with_tree(tree: DecisionTree, features: Array<Double>) -> Double {
  match tree.root {
    None => 0.0,
    Some(root) => predict_node(root, features)
  }
}

fn predict_node(node: DecisionNode, features: Array<Double>) -> Double {
  if node.is_leaf {
    match node.class_value {
      None => 0.0,
      Some(val) => val
    }
  } else {
    let feature_value = features[node.feature_index]
    
    if feature_value <= node.threshold {
      match node.left {
        None => 0.0,
        Some(left_node) => predict_node(left_node, features)
      }
    } else {
      match node.right {
        None => 0.0,
        Some(right_node) => predict_node(right_node, features)
      }
    }
  }
}

pub fn create_rule_engine(default_result: String) -> RuleEngine {
  {
    rules: [],
    default_result: default_result,
  }
}

pub fn add_rule(mut engine: RuleEngine, feature_name: String, threshold: Double, condition: (String, Double) -> Bool, result: String) -> RuleEngine {
  let rule: Rule = {
    condition: condition,
    threshold: threshold,
    feature_name: feature_name,
    result: result,
  }
  
  engine.rules.push(rule)
  engine
}

pub fn evaluate_rules(engine: RuleEngine, feature_values: HashMap<String, Double>) -> String {
  for rule in engine.rules {
    match feature_values.get(rule.feature_name) {
      None => continue,
      Some(value) => {
        if rule.condition(rule.feature_name, value) {
          return rule.result
        }
      }
    }
  }
  
  engine.default_result
}

pub fn create_statistical_model() -> StatisticalModel {
  {
    mean: 0.0,
    std_dev: 0.0,
    min_val: 0.0,
    max_val: 0.0,
    is_fitted: false,
  }
}

pub fn fit_statistical_model(mut model: StatisticalModel, data: Array<Double>) -> StatisticalModel {
  if data.length() == 0 {
    return model
  }
  
  let n = data.length().to_double()
  
  let mut sum = 0.0
  let mut min_val = data[0]
  let mut max_val = data[0]
  
  for i = 0; i < data.length(); i = i + 1 {
    let val = data[i]
    sum = sum + val
    if val < min_val {
      min_val = val
    }
    if val > max_val {
      max_val = val
    }
  }
  
  let mean = sum / n
  
  let mut variance_sum = 0.0
  for i = 0; i < data.length(); i = i + 1 {
    let diff = data[i] - mean
    variance_sum = variance_sum + diff * diff
  }
  
  let std_dev = @math.sqrt(variance_sum / n)
  
  model.mean = mean
  model.std_dev = std_dev
  model.min_val = min_val
  model.max_val = max_val
  model.is_fitted = true
  
  model
}

pub fn is_anomaly_statistical(model: StatisticalModel, value: Double, z_threshold: Double) -> Bool {
  if not model.is_fitted {
    return false
  }
  
  if model.std_dev == 0.0 {
    return value != model.mean
  }
  
  let z_score = (value - model.mean) / model.std_dev
  
  @math.abs(z_score) > z_threshold
}

pub fn get_anomaly_score(model: StatisticalModel, value: Double) -> Double {
  if not model.is_fitted || model.std_dev == 0.0 {
    return 0.0
  }
  
  @math.abs((value - model.mean) / model.std_dev)
}

pub fn create_lightweight_engine(model_type: InferenceModelType) -> LightweightInferenceEngine {
  {
    decision_tree: None,
    rule_engine: None,
    statistical_model: create_statistical_model(),
    model_type: model_type,
  }
}

pub fn hybrid_predict(engine: LightweightInferenceEngine, features: Array<Double>, feature_map: HashMap<String, Double>) -> (Double, String, Bool) {
  let mut tree_prediction = 0.0
  let mut rule_result = ""
  let mut statistical_anomaly = false
  
  match engine.model_type {
    DecisionTreeOnly => {
      match engine.decision_tree {
        None => (0.0, "", false),
        Some(tree) => {
          tree_prediction = predict_with_tree(tree, features)
          (tree_prediction, "", false)
        }
      }
    },
    RuleEngineOnly => {
      match engine.rule_engine {
        None => (0.0, engine.default_result, false),
        Some(engine) => {
          rule_result = evaluate_rules(engine, feature_map)
          (0.0, rule_result, false)
        }
      }
    },
    StatisticalOnly => {
      if features.length() > 0 {
        statistical_anomaly = is_anomaly_statistical(engine.statistical_model, features[0], 3.0)
      }
      (0.0, "", statistical_anomaly)
    },
    Hybrid => {
      match engine.decision_tree {
        None => (),
        Some(tree) => tree_prediction = predict_with_tree(tree, features)
      }
      
      match engine.rule_engine {
        None => rule_result = "default",
        Some(re) => rule_result = evaluate_rules(re, feature_map)
      }
      
      if features.length() > 0 {
        statistical_anomaly = is_anomaly_statistical(engine.statistical_model, features[0], 3.0)
      }
      
      (tree_prediction, rule_result, statistical_anomaly)
    }
  }
}
