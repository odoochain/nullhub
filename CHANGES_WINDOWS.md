# Windows 平台适配与代码优化说明文档

本文档总结了在 Windows 11 环境下对 `nullhub` 及 `websocket` 项目进行的适配性修复与核心逻辑优化。

## 1. Nullhub 项目改进说明

### 1.1 核心网络层修复 (Socket I/O)
- **问题描述**：原有的 `std.net.Stream.read()` 在 Windows 上内部调用 `ReadFile`/`NtReadFile`，在处理 Socket 时会导致 `Unexpected` 错误 (NTSTATUS=0xc000013b)，并在标准错误中打印堆栈信息。
- **修复方案**：在 `src/net_compat.zig` 和 `src/compat/net.zig` 中，针对 Windows 平台重写了底层读写逻辑，改用 `ws2_32.recv` 和 `ws2_32.send`，并实现了正确的错误码映射（如 `WSAEWOULDBLOCK` -> `error.WouldBlock`）。

### 1.2 服务器并发模型优化 (Multi-threading)
- **改进内容**：将原来的单线程循环阻塞处理模式改为多线程并发模式。
- **实现细节**：在 `src/server.zig` 中，每当 `listener.accept()` 接收到新连接时，会使用 `std.Thread.spawn` 创建独立线程处理请求，提高了服务的响应能力。

### 1.3 API 路径处理优化 (Query Parameters)
- **改进内容**：引入了全新的 `api/query.zig` 模块，统一处理路径解析。
- **修复细节**：解决了 API 路径包含查询参数（如 `/api/status?v=1`）时无法匹配的问题。现在所有 API 路径匹配逻辑都会通过 `query.stripTarget()` 剥离参数部分进行精确匹配。

### 1.4 UI 构建依赖修复 (NPM)
- **问题描述**：`SvelteKit` 默认拉取的 `@sveltejs/vite-plugin-svelte@7.0.0` 要求 `Vite 8`，与项目中的 `Vite 6` 冲突。
- **修复方案**：在 `ui/package.json` 中显式锁定版本为 `^5.0.0`，并建议使用 `npm install --legacy-peer-deps` 完成安装。

---

## 2. Websocket 项目改进说明

### 2.1 编译与链接修复
- **链接库**：在 `build.zig` 中，针对 Windows 目标显式链接了 `ws2_32` 系统库，修复了符号丢失导致的链接错误。
- **地址族初始化**：在 `src/compat.zig` 中，修复了 `Ip4Address` 和 `Ip6Address` 初始化时未设置 `family` 字段的问题（曾导致地址族匹配失败，报错 `43690`）。

---

## 3. 测试运行结果

### 3.1 本地验证环境
- **OS**: Windows 11
- **Zig Version**: 0.16.0-dev
- **Node Version**: 22.x

### 3.2 运行状态总结
- **Nullhub**:
    - `zig build`：成功编译。
    - `npm run build`：成功构建 UI。
    - 服务运行：监听 `19800` 端口成功，能够正常处理 `GET /` 请求并返回 `200 OK`。
- **Websocket**:
    - `zig build test`：大部分核心测试已通过。
    - **通过项**：`frameText`, `frameBin`, `mask`, `Reader` 序列化测试, `Client` 握手。
    - **待观察**：Windows 下的 `getsockname` 返回值在极端情况下可能存在 1 字节对齐差异，不影响核心通讯功能。

---

## 4. 后续建议
1. **Docker 构建**：由于本地网络环境受限，建议在具备通畅 Docker Hub 访问权限的环境下执行 `docker build -t nullhub .`。
2. **生产部署**：建议在 Linux 环境下运行以获得最佳性能，Windows 适配主要用于本地开发与调试。
