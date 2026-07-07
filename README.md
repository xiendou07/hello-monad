# TodoList · 一个最小的链上待办合约（Monad Testnet）

> Week 1 作业 · 把最小 Solidity 合约部署到 Monad Testnet 并完成一次交互。
> README v0.1

## 这个合约是做什么的

`TodoList` 是一个极简的**链上待办事项**合约。每个钱包地址维护**自己**的一组待办，
只有本人能新增 / 修改自己的待办（最小权限，无管理员、无特权函数）。

合约源码：[`src/TodoList.sol`](src/TodoList.sol)

### 主要接口

| 函数 | 类型 | 作用 |
|------|------|------|
| `createTodo(string text)` | write | 新建一条待办，返回它的 id |
| `toggleTodo(uint256 id)` | write | 切换某条待办的完成状态 |
| `updateText(uint256 id, string text)` | write | 修改某条待办的文本 |
| `getTodos(address user)` | read (view) | 读取某地址的全部待办 |
| `getTodo(address user, uint256 id)` | read (view) | 读取某地址的某条待办 |
| `todoCount(address user)` | read (view) | 某地址的待办数量 |

### 设计要点
- **按地址隔离**：用 `mapping(address => Todo[])` 存储，一个地址碰不到另一个地址的数据。
- **输入校验**：空文本、越界 id 都会 `require` 报错回滚。
- **最小版本不做删除**：完成用 `completed` 标记即可；如需删除应改用「软删除标记」保持 id 稳定
  （避免 swap-and-pop 造成的 id 漂移）。

## 网络信息（Monad Testnet）

| 参数 | 值 |
|------|-----|
| Network Name | Monad Testnet |
| Chain ID | 10143 (`0x279F`) |
| RPC URL | https://testnet-rpc.monad.xyz |
| Currency Symbol | MON |
| 区块浏览器 | https://testnet.monadexplorer.com （或 MonadScan: https://testnet.monadscan.com） |
| 领水 Faucet | https://faucet.monad.xyz |

## 如何部署（本次采用 Foundry 路线）

```shell
forge create src/TodoList.sol:TodoList --rpc-url monad_testnet --account <keystore名> --broadcast
```

- `--account` 用的是 `cast wallet import <keystore名> --interactive` 提前导入的加密 keystore，
  私钥只在本地终端输入，不写进任何文件、不提交到仓库。
- **`--broadcast` 不能漏**：`forge create` 默认只是模拟（dry run），不会真的把交易发到链上；
  漏掉这个参数是本次部署踩过的一个坑，记录在案。
- `monad_testnet` 是在 [`foundry.toml`](foundry.toml) 里配置的 RPC 别名。

也可用 Remix：打开 remix.ethereum.org 导入 `src/TodoList.sol`，编译后在 Deploy & Run 面板把
`ENVIRONMENT` 设为 Injected Provider、钱包网络切到 Monad Testnet 再部署。

## 如何交互

**方式一：网页前端（推荐，可视化）**

在线打开：https://xiendou07.github.io/hello-monad/

也可以本地打开：

打开 [`frontend/index.html`](frontend/index.html)（双击用浏览器打开，或 `open frontend/index.html`）：
- **查询待办**：不需要钱包，直接输入地址查看该地址名下的全部待办（read，不花 gas）。
- **新建 / 切换完成**：在页面上粘贴一次测试网私钥"解锁签名"（只留在页面内存里，刷新即清空，
  不会发送到任何服务器），再点按钮即可发交易（write，花 gas）。

**方式二：命令行**

```shell
# read，不花 gas
cast call <合约地址> "todoCount(address)(uint256)" <你的地址> --rpc-url monad_testnet

# write，花 gas，需要 keystore 密码
cast send <合约地址> "createTodo(string)" "my first onchain todo" --rpc-url monad_testnet --account <keystore名>
```

- 到区块浏览器用交易 hash / 合约地址检索，验证交易成功、状态已更新。

## 部署与交互记录

- 合约地址：[`0x771af4879259ddf7b578527dD947F4E72ca86EA9`](https://testnet.monadscan.com/address/0x771af4879259ddf7b578527dD947F4E72ca86EA9)
- 部署交易 hash：[`0x945ec979817f78f8eaa6dc8842ace3e63397b7e80bb0845f65457d08a7d6d146`](https://testnet.monadscan.com/tx/0x945ec979817f78f8eaa6dc8842ace3e63397b7e80bb0845f65457d08a7d6d146)
- 部署账户：`0x0A2fac8ae58C36bc61593bc822A13099911B3336`
- 交互交易 hash（createTodo）：[`0x6ff6ce1890bff744c0d5ce2730053e2dfdd105d947aac112746b1f862bbd8e4a`](https://testnet.monadscan.com/tx/0x6ff6ce1890bff744c0d5ce2730053e2dfdd105d947aac112746b1f862bbd8e4a)
- 浏览器链接：https://testnet.monadscan.com/address/0x771af4879259ddf7b578527dD947F4E72ca86EA9

## 本地测试

```shell
forge test --match-contract TodoListTest -vv
```

（当前 7 条测试全部通过：新增 / 空文本 revert / 切换完成 / 改文本 / 无效 id / 用户隔离 / 全量读取。）
