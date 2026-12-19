# CodeArts 代码索引对照实验（Kafka 3.9.0 手动实操）

> 语言：**中文** ｜ [English](codebase_readme.md)
>
> 视频版（7 分 13 秒，1920×1200，约 104 MB，点击为下载）：
> [codebases_demo.mp4](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.1.0/codebases_demo.mp4)

## 这个 Demo 要展示什么

- **对照测试**：使用 Kafka 3.9.0，分别在代码索引关闭和开启时提出同一个问题。
- **检索路径不同**：索引关闭时，explore SubAgent 会逐个读取项目文件；索引开启后，运行过程可以使用 CodeSemanticSearch 进行语义检索。
- **实测耗时差异**：本次演示中，索引开启后耗时 1 分 41 秒，关闭时耗时 10 分 46 秒，约为关闭时的 1/6.4。

## 代码仓索引的优势：为什么 Graph + Vector 双索引更快更准

面对像 Apache Kafka 这样的大型代码仓，如果不开索引，Agent 只能靠关键词检索（如 `grep`）、目录遍历和逐文件读取做多轮试探，不仅耗时拉长，也容易在庞杂的目录里遗漏跨文件的调用关系。

CodeArts Codebase 采用**本地 Graph + 云端 Vector 双索引**，提前把代码仓建好结构索引和语义索引，把「盲找文件」变成「直接定位上下文」：

![代码仓索引：Graph 与 Vector 双索引原理图](images/codebase-graph-vector-zh.png)

1. **按 AST 语法结构解析，不把代码切碎**：构建索引时先解析代码的抽象语法树（AST），识别模块、导入、类、函数和调用关系，切分代码块时保持函数和类的完整。
2. **本地 Graph 抓清结构关系**：在本地构建代码关系图谱，记录调用、依赖和继承路径（例如 `LoginGuard.check → authenticate → session.verify`），顺着调用链直接找到关联文件，不必靠关键词猜。
3. **云端 Vector 匹配自然语言语义**：将结构化切分后的代码块向量化并存入云端索引，提问时可直接按语义命中相关代码片段（例如问「鉴权逻辑在哪里」，直接触发 `CodeSemanticSearch`）。
4. **双路汇聚给 Agent**：查询时将 Graph 的调用链与 Vector 的语义片段一起送入 Agent，直接提供相关代码上下文，减少逐个翻文件的开销。在本案例的 Kafka 3.9.0 实测中，同一问题的耗时从 10 分 46 秒降到 1 分 41 秒。

> 原理互动演示：[Graph 与 Vector 双索引（中文版第 21 页）](https://huaweiaislides.qwadada.workers.dev/ppts/huaweiai/?lang=zh#slide=21) ｜ [English Slide 21](https://huaweiaislides.qwadada.workers.dev/ppts/huaweiai/?lang=en#slide=21)

## 1. 下载合适的project，本次案例下载开源的apache kafka开源项目

- 选择kafka 3.9.0版本，下载链接： https://github.com/apache/kafka/releases/tag/3.9.0

  ![kafka 3.9.0 发布页与下载链接](images/image.png)

- 本地解压：

  ![本地解压后的 kafka-3.9.0 目录](images/image-1.png)

## 2. 打开codearts agent，选择kafka路径为project，检查本地索引开关是否是关闭的

![CodeArts Agent 打开 kafka-3.9.0 工作区，Local Index 开关关闭，Cloud Index 显示 No index](images/image-2.png)

## 3. 打开右侧边栏，登录账号，选择合适模型，输入prompt：

```
Where is the authentication module of this project? Analyze it.
```

等待完成，检查结果

![索引关闭时提问，模型启动 explore SubAgent 读取项目文件](images/image-3.png)

可以看到上图，会启动一个subagent去读取project的文件

测试完成记录时间 10 min 46 s：

![索引关闭时的回答，界面显示 Completed 10min 46s](images/image-4.png)

## 4. 打开索引开关，等待索引创建

![CodeArts Agent 中 Cloud Index 创建进度 100%](images/image-5.png)

![CodeArts 控制台 Repository Index 中 kafka-3.9.0 正在解析](images/image-6.png)

## 5. 等待索引创建完成之后再次提问，输入prompt，观察结果：

```
Where is the authentication module of this project? Analyze it.
```

注意：有时正常提问不一定触发索引查询，这个时候需要稍微调整一下prompt：

```
Where is the authentication module of this project? Analyze it. Use CodeSemanticSearch first.
```

正常情况下，可以看到思考过程开始就会启动CodeSemanticSearch，而不是启动explore SubAgent去读取项目文件，如下图

![思考过程一开始就调用 CodeBase: CodeSemanticSearch（Thinking 22s），而不是启动 explore SubAgent 去读取项目文件](images/image-7.png)

等待完成，检查结果

![索引开启后的回答，界面显示 Completed 1min 41s，回答引用了 CodeSemanticSearch](images/image-8.png)

## 对照结果

| 索引开关 | 实际触发的路径 | 耗时 |
| --- | --- | --- |
| 关闭 | 启动 explore SubAgent 逐个读项目文件 | 10 min 46 s |
| 开启 | 思考一开始就调用 CodeSemanticSearch 语义检索 | 1 min 41 s |

同一个问题，索引开启后耗时约为关闭时的 1/6.4（646 s → 101 s）。
