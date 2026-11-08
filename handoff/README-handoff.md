# 交接包说明（无需共享任何密钥）

这个目录是为了让**没有登录/没有 GitHub 账号的人**也能拿到 `title-3d-forward-plus` 分支的完整改动。

前提：`SSC-STUDIO/Rustgrave` 是**公开仓库**（anonymous API 返回 `"private": false`），所以
**读/克隆不需要登录，也不需要密钥**。只有 "push 分支" 和 "开 PR" 需要操作者自己的 GitHub 账号——
这是 GitHub 的设计，任何 token/密钥本质上就是"某个账号的登录凭证"，无法绕过。

## 方式 A：对方有 GitHub 账号（推荐，最省事）

不需要任何密钥，也不需要把我这边的 token 给出去：

```bash
git clone https://github.com/SSC-STUDIO/Rustgrave.git
cd Rustgrave

# 直接从公开远端拉我的分支（只读操作，无需登录）
git fetch origin title-3d-forward-plus:title-3d-forward-plus
git switch title-3d-forward-plus

# 自己的 fork 上开发：先在 GitHub 网页 Fork，然后
git remote add fork https://github.com/<对方的用户名>/Rustgrave.git
git push -u fork title-3d-forward-plus
```

然后在浏览器打开：

```
https://github.com/SSC-STUDIO/Rustgrave/compare/master...<对方的用户名>:title-3d-forward-plus
```

点 "Create pull request" 即可。全程不需要把任何密钥交给别人。

> 如果对方需要**直接往 SSC-STUDIO/Rustgrave 推分支**：仓库 Settings → Collaborators → 邀请对方的
> GitHub 账号（对方免费注册即可）。这是唯一安全、可撤销的授权方式；合作结束移除即可。

## 方式 B：对方连 GitHub 账号都没有

用本目录的 patch 系列（`*.patch`，6 个提交，共约 1.4 MB，已含二进制文件）：

```bash
git clone https://github.com/SSC-STUDIO/Rustgrave.git
cd Rustgrave
# 把本目录的 *.patch 拷到仓库里任意位置（例如 patch/），然后：
git am patch/00*.patch
# 现在工作区就是 title-3d-forward-plus 的完整状态（含 HANDOFF.md）
```

本地改完、测试完，等注册好账号（或在任意一台已登录的机器上）再 `git push` + 开 PR 即可。
patch 是纯文本可传网盘/微信/邮件，不需要任何凭据。

## 方式 C：对方想在这台机器上继续

这台机器的 git 凭据管理器里已经有可用的 push 凭据（我刚刚就是用它推的分支），所以**在这台机器上
`git push` 是通的**，不需要再要密钥。开 PR 时用浏览器登录（或让对方自己 `gh auth login`，
`gh` 会走浏览器/设备码登录，也不需要把 token 发给任何人）。

## 关于"给我一个密钥"

不能给，也不建议任何人给：

1. **我手上没有有效密钥**：`gh auth status` 显示 keyring 里的 token 已失效（所以 CLI 开不了 PR）。
2. **Token 不是"仓库权限"，是"账号权限"**：拿到 token 的人可以以账号身份 push、删仓库、读所有私有仓库。
   即使是 fine-grained PAT，也等于把账号的这一块权限借出去；一旦泄露需要立刻吊销。
3. **PR 必须由一个 GitHub 账号发起**：没有"免登录 PR 密钥"这种东西。

如果确实需要自动化（CI/脚本）而不是人肉接力，正确做法是**账号所有者自己**创建短期 token：

1. GitHub → Settings → Developer settings → Personal access tokens → **Fine-grained tokens** → Generate new
2. Repository access: 只选 `SSC-STUDIO/Rustgrave`
3. Permissions: `Contents: Read and write`、`Pull requests: Read and write`（不要勾 Administration）
4. Expiration: 7 天（用完即删/吊销）
5. 只能由所有者本人在受控机器上使用；**不要贴到聊天、文档、脚本里**，用
   `git config --local credential.helper store` 或系统凭据管理器保存

同理，如果只是想让对方能 **push** 而不要账号级权限，可以给仓库配 **Deploy Key（write）**：
repo Settings → Deploy keys → Add deploy key，勾选 "Allow write access"。这是仓库级、可随时删除的，
但注意 Deploy Key 只能推/拉代码，**不能开 PR**（PR 仍需账号）。

## 本目录文件

| 文件 | 说明 |
|---|---|
| `0001..0006-*.patch` | `master..title-3d-forward-plus` 的 6 个提交（`git format-patch --binary`），按序 `git am` 即可 |
| `README-handoff.md` | 本说明 |

分支本身已发布在：https://github.com/SSC-STUDIO/Rustgrave/tree/title-3d-forward-plus
仓库内说明见：`HANDOFF.md`（分支根目录）。
