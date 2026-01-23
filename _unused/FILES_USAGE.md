# 文件使用说明文档

## Estimator 文件夹

### 正在使用的文件

#### estimator_llm.py ✅

**作用**：使用 LLM 进行评估的核心评估器

**功能**：
- 初始化 LLM 链
- 应用评估器到数据集
- 计算使用量

**使用场景**：
- 作为 annotator：标注样本（生成 ground truth）
- 作为 predictor：预测样本

**使用位置**：
- `eval/eval_utils.py` - ranking 函数中使用
- `run_generation_pipeline.py` - 生成任务中使用

**配置示例**：
```yaml
predictor:
    method : 'llm'
    config:
        prompt: 'prompts/predictor_completion/prediction_generation.prompt'
        llm:
            type: 'OpenAI'
            name: 'qwen/qwen3-235b-a22b'
```

### 未使用的文件

#### estimator_argilla.py ❌

**作用**：使用 Argilla 平台进行人工标注

**功能**：
- 连接到 Argilla 平台
- 上传待标注样本
- 从 Argilla 获取标注结果
- 打开浏览器进行人工标注

**为什么未使用**：
- Argilla 是一个标注平台，需要人工介入
- 我们的实验完全自动化，不需要人工标注
- 配置文件中没有使用 Argilla

**原始项目中的用途**：
- 用于需要人工标注的场景
- 提供可视化的标注界面
- 支持多人协作标注
- 适用于需要高质量人工标注的任务

**配置示例**（原始）：
```yaml
annotator:
    method : 'argilla'
    config:
        api_url: 'https://...'
        api_key: '...'
        workspace: '...'
        time_interval: 10
```

#### estimator_llm_batch.py ❌

**作用**：使用多个 LLM 进行批量评估，然后聚合结果

**功能**：
- 初始化多个 LLM 评估器
- 使用不同的指令或模型
- 聚合多个评估结果（max、min、mean、median、majority、exist、all）

**为什么未使用**：
- 我们的实验只使用单个 LLM
- 不需要多个 LLM 的聚合
- 配置文件中没有相关配置

**原始项目中的用途**：
- 使用多个不同的提示词或模型
- 通过聚合提高准确性
- 适用于需要高准确性的场景
- 可以通过投票机制减少单一模型的偏差

**聚合模式**：
- `max`: 取最大值
- `min`: 取最小值
- `mean`: 取平均值
- `median`: 取中位数
- `majority`: 取众数
- `exist`: 任一为 Yes 则为 Yes
- `all`: 所有为 Yes 则为 Yes

**配置示例**（原始）：
```yaml
predictor:
    method : 'llm_batch'
    config:
        aggregation_mode: 'majority'
        instructions:
            - 'Instruction 1'
            - 'Instruction 2'
            - 'Instruction 3'
        estimator_config:
            llm:
                type: 'OpenAI'
                name: 'gpt-4'
```

---

## Examples 文件夹

### benchmark_dataset.csv ❌

**作用**：基准测试数据集

**为什么未使用**：
- 代码中没有引用这个文件
- 我们的实验使用动态生成的样本

**原始项目中的用途**：
- 用于测试和验证系统
- 提供标准的测试数据
- 用于性能基准测试
- 确保系统在各种数据上都能正常工作

**可能的内容**：
- 预定义的测试样本
- 标准的基准数据
- 用于回归测试的数据

---

## Prompts 文件夹

### 正在使用的文件夹

#### meta_prompts_classification/ ✅

**作用**：分类任务的元提示词

**文件列表**：
- `initial.prompt` - 初始提示词（Step 0）
- `step_prompt.prompt` - 步骤提示词（生成新提示词）
- `step_samples.prompt` - 步骤样本提示词（生成新样本）
- `error_analysis.prompt` - 错误分析提示词
- `output_schemes.py` - 输出模式定义

**为什么使用**：
- 用于分类任务实验（Spoiler Detection、Sentiment Analysis、PG Detection）
- 包含完整的迭代优化流程所需的提示词

**使用位置**：
- `config/config_default.yml` - 默认配置
- `config/config_diff/config_ranking.yml` - 排序任务配置

**配置示例**：
```yaml
meta_prompts:
    folder: 'prompts/meta_prompts_classification'
    num_workers: 1
    num_generated_samples: 2
    num_initialize_samples: 2
```

#### meta_prompts_generation/ ✅

**作用**：生成任务的元提示词

**文件列表**：
- `initial.prompt` - 初始提示词（Step 0）
- `step_prompt.prompt` - 步骤提示词（生成新提示词）
- `step_samples.prompt` - 步骤样本提示词（生成新样本）
- `error_analysis.prompt` - 错误分析提示词
- `output_schemes.py` - 输出模式定义（包含解析器函数）

**为什么使用**：
- 用于生成任务实验（Movie Review Generation）
- 包含完整的迭代优化流程所需的提示词
- 包含解析器函数（initial_parser、step_samples_parser）用于处理多样本字符串

**使用位置**：
- `config/config_diff/config_generation.yml` - 生成任务配置

**配置示例**：
```yaml
meta_prompts:
    folder: 'prompts/meta_prompts_generation'
    num_workers: 1
    num_generated_samples: 2
    num_initialize_samples: 2
```

**特殊功能**：
- `output_schemes.py` 包含解析器函数：
  - `initial_parser`: 解析初始样本
  - `step_samples_parser`: 解析步骤样本
  - 使用正则表达式将多样本字符串拆分为单个样本

#### predictor_completion/ ✅

**作用**：完成任务的预测器提示词

**文件列表**：
- `prediction_generation.prompt` - 生成任务预测提示词
- `prediction.prompt` - 通用预测提示词
- `prediction_verbose.prompt` - 详细预测提示词
- `output_schemes.py` - 输出模式定义

**为什么使用**：
- 用于生成任务的预测器
- prediction_generation.prompt 用于生成电影评论

**使用位置**：
- `config/config_diff/config_generation.yml` - 生成任务配置
- `config/config_default.yml` - 默认配置

**配置示例**：
```yaml
predictor:
    method : 'llm'
    config:
        prompt: 'prompts/predictor_completion/prediction_generation.prompt'
```

#### modifiers/ ✅

**作用**：提示词修改器

**文件列表**：
- `modifiers.yml` - 修改器配置
- `ranker_prompt_mod.prompt` - 排序器提示词修改器
- `ranker_task_desc_mod.prompt` - 排序器任务描述修改器

**为什么使用**：
- 用于将生成任务转换为分类任务
- 在 `run_generation_pipeline.py` 中使用

**使用位置**：
- `utils/config.py` - modify_input_for_ranker 函数中使用

**配置示例**：
```yaml
modifiers:
  ranker:
    prompt_mod: 'prompts/modifiers/ranker_prompt_mod.prompt'
    task_desc_mod: 'prompts/modifiers/ranker_task_desc_mod.prompt'
```

### 未使用的文件夹

#### meta_prompts_completion/ ❌

**作用**：完成任务的元提示词

**为什么未使用**：
- 我们的实验不涉及完成任务
- 配置文件中没有使用

**原始项目中的用途**：
- 用于文本完成任务（如补全句子）
- 不同于分类或生成任务
- 适用于需要补全文本的场景

#### meta_prompts_ranking/ ❌

**作用**：排序任务的元提示词

**为什么未使用**：
- 我们的实验使用的是分类任务（Yes/No），不是排序任务
- 配置文件中没有使用

**原始项目中的用途**：
- 用于需要对输出进行排序的任务
- 如对多个选项进行评分排序
- 适用于需要量化比较的场景

#### predictor/ ❌

**作用**：通用预测器提示词

**为什么未使用**：
- 我们的实验使用 predictor_completion
- 配置文件中没有使用

**原始项目中的用途**：
- 用于分类任务的预测器
- 被 predictor_completion 替代
- 更通用的预测器

---

## 依赖文件

### 正在使用的文件

#### requirements.txt ✅

**作用**：Python 依赖管理文件

**为什么使用**：
- 简单易懂
- 所有 Python 开发者都熟悉
- 兼容性好
- 版本明确，方便复现

**安装方式**：
```bash
pip install -r requirements.txt
```

### 未使用的文件

#### Pipfile ❌

**作用**：Pipenv 工具的依赖文件

**为什么未使用**：
- 项目不需要复杂的依赖管理
- requirements.txt 足够满足需求

#### Pipfile.lock ❌

**作用**：Pipenv 的锁定文件

**为什么未使用**：
- 不使用 Pipenv，所以不需要

#### pyproject.toml ❌

**作用**：现代化 Python 项目配置文件

**为什么未使用**：
- 项目不需要构建工具
- requirements.txt 足够满足需求

---

## 总结

### 正在使用的核心文件

**Estimator**：
- ✅ estimator_llm.py

**Prompts**：
- ✅ meta_prompts_classification/
- ✅ meta_prompts_generation/
- ✅ predictor_completion/
- ✅ modifiers/

**Dependencies**：
- ✅ requirements.txt

### 未使用的文件

**Estimator**：
- ❌ estimator_argilla.py（Argilla 标注平台）
- ❌ estimator_llm_batch.py（批量 LLM 评估器）

**Examples**：
- ❌ benchmark_dataset.csv（基准测试数据）

**Prompts**：
- ❌ meta_prompts_completion/（完成任务）
- ❌ meta_prompts_ranking/（排序任务）
- ❌ predictor/（通用预测器）

**Dependencies**：
- ❌ Pipfile
- ❌ Pipfile.lock
- ❌ pyproject.toml

### 为什么有些文件未使用

1. **功能不需要**：
   - Argilla 标注平台：我们的实验完全自动化
   - 批量 LLM 评估器：我们只使用单个 LLM
   - 排序任务：我们使用分类任务

2. **任务类型不同**：
   - 完成任务：我们的任务是生成电影评论，不是补全
   - 排序任务：我们使用二元分类（Yes/No）

3. **依赖管理简化**：
   - requirements.txt 足够满足需求
   - 不需要复杂的依赖管理工具