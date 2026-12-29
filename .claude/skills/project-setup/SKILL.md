---
name: project-setup
description: >-
  空の GitHub リポジトリをクローンした直後に、プロジェクトの初期設定をまとめて行う。空コミット、private_docs/ の作成、
  .gitignore、LICENSE、README、CLAUDE.md、GitHub テンプレート、CI、コードの骨組みまでを用意して PR をマージする。
  「プロジェクトをセットアップして」「リポジトリの初期設定をして」と言われたとき、または /project-setup コマンドから起動する。
  既存のリポジトリに「Muse × Claude Code の開発ループを設定して」と言われたときにも使える。
---

# プロジェクトセットアップ（project-setup）

空のリポジトリを、`/dev-loop` で開発を始められる状態にする。
雛形はこのスキルの `templates/` にある。

## 原則

- **質問は最初の 1 回だけ**。回答を得たら、マージまで確認を取らずに進める。
- **既存のファイルを上書きしない**。
- **使わないものは作らない**。中身の無い文書や、動かない CI を置かない。

## 手順

### 1. 状態を確認する

```bash
git status -sb
git ls-remote --heads origin
git log --oneline -5
gh repo view --json nameWithOwner,description,visibility
```

| 状態                     | 対応                                     |
| ------------------------ | ---------------------------------------- |
| コミットもファイルも無い | 手順 2 へ進む                            |
| 前回のセットアップの途中 | 残りの手順だけを行う                     |
| それ以外の内容がある     | 空のリポジトリ用である旨を伝えて終了する |

### 2. 方針を決める

起動時の引数とリポジトリの説明から次の項目を推測し、不明なものだけを **1 回にまとめて**質問する。

| 項目                                            | 既定値                       |
| ----------------------------------------------- | ---------------------------- |
| 目的（何を作るか）                              | 必ず確認する                 |
| 言語と種類（ライブラリ / CLI / Web アプリなど） | 目的から提案する             |
| 文書、issue、PR、コミットの言語                 | 英語                         |
| ライセンス                                      | 公開なら MIT、非公開なら無し |

### 3. 初期コミットを作る

```bash
git branch -M main
git commit --allow-empty -m "chore: initial commit"
git push -u origin main
```

`main` に直接 push するのはこの 1 回だけにする。以降の変更は PR で入れる。

### 4. private_docs/ を作る

`private_docs/` は、公開しない設計メモや計画を置くフォルダ。**コミットしない**。
ファイルを置く前に、無視されることを確認する。

```bash
mkdir -p private_docs
git check-ignore -q private_docs/plan.md || echo "private_docs/" >> .git/info/exclude
```

`private_docs/plan.md` に、手順 2 で決めた目的、対象範囲、作らないもの、最初に取り組むタスクの候補を書く。
決まっていないことは、推測で埋めずに「未定」と書く。

### 5. issue とブランチを作る

「Project setup」の issue を作り、その番号でブランチを切る。

```bash
gh issue create --title "Project setup" --body "<用意するものの一覧>"
git switch -c chore/<issue番号>-project-setup
```

### 6. 雛形を配置する

`templates/common/` と、言語に合う雛形をコピーする。

| 雛形                                     | 配置先                         |
| ---------------------------------------- | ------------------------------ |
| `common/gitignore` + `<言語>/gitignore`  | `.gitignore`（1 つにまとめる） |
| `common/github/`、`<言語>/github/`       | `.github/`                     |
| `common/README.md`、`common/CLAUDE.md`   | ルート                         |
| `python/pyproject.toml`、`python/tests/` | ルート                         |
| `python/src/package/`                    | `src/<パッケージ名>/`          |

`@@...@@` を実際の値に置き換える。

| 記号                                                             | 値                                               |
| ---------------------------------------------------------------- | ------------------------------------------------ |
| `@@OWNER@@` / `@@REPO@@`                                         | `gh repo view` の `nameWithOwner`                |
| `@@DESCRIPTION@@`                                                | 1 文の説明                                       |
| `@@PACKAGE@@`                                                    | import 名（小文字とアンダースコア）              |
| `@@AUTHOR@@`                                                     | `git config user.name`。メールアドレスは書かない |
| `@@LICENSE@@`                                                    | SPDX 識別子（`MIT` など）                        |
| `@@INSTALL@@` `@@LINT@@` `@@FORMAT@@` `@@TYPECHECK@@` `@@TEST@@` | 実際に動くコマンド                               |

- `LICENSE` は `gh api licenses/<キー（mit など）> -q .body` で取得し、`[year]` と `[fullname]` を置き換える。
  ライセンス無しの場合は、README と `pyproject.toml` のライセンス表記も消す。
- 文書の言語が英語以外なら、雛形の文章を翻訳する。
- 非公開リポジトリでは `ISSUE_TEMPLATE/` を省く。
- `CONTRIBUTING.md`、`CODE_OF_CONDUCT.md`、`SECURITY.md`、`CHANGELOG.md` は、頼まれたときか、公開やリリースの準備をするときに追加する。

#### Python

`uv`、`ruff`、`mypy`、`pytest` を使い、`src/` レイアウトにする。
ライブラリとして配布しない場合は、CI の Python は 1 バージョンでよい。
`uv sync` で作られる `uv.lock` もコミットする。

#### それ以外の言語

雛形は `common/` だけを使い、骨組みは公式の生成ツールの最新版で作る（Svelte なら `npx sv create`）。
CI は `python/github/workflows/ci.yml` と同じ構成（lint、型チェック、テスト）で書く。
action は最新リリースのコミット SHA で固定し、バージョンをコメントに残す。
バックエンドとフロントエンドがある場合は、ディレクトリを分け、CI のジョブも分ける。

### 7. 検証する

- 置き換え漏れが無い: `git grep --untracked -n '@@[A-Z]*@@'` が何も出力しない
- `CLAUDE.md` に書いたコマンドが、すべて成功する
- `git status --short` に `private_docs/` や `.env` が出ない

失敗したら直す。同じ原因で **3 回**直らなければ、状況を報告して止まる。

### 8. PR を作ってマージする

次の単位で分けてコミットする。形式は `<type>(#<issue番号>): <説明>` とする。

1. `.gitignore`、`LICENSE`
2. コードの骨組みとツールの設定
3. CI と GitHub テンプレート
4. `README.md`、`CLAUDE.md`

```bash
git push -u origin HEAD
gh pr create --base main --title "chore(#<issue番号>): project setup" --body "<変更内容と検証結果>

Closes #<issue番号>"
gh pr checks <PR番号> --watch
gh pr merge <PR番号> --merge
```

push の直後は CI がまだ登録されておらず、`gh pr checks` が失敗することがある。少し待ってから再実行する。
CI が red なら直す。green になったらマージし、ルートを `main` に戻す。

```bash
git switch main
git pull --ff-only
git branch -d chore/<issue番号>-project-setup
git push origin --delete chore/<issue番号>-project-setup
```

### 9. 報告する

作成したもの、検証結果、`private_docs/plan.md` にあるタスクの候補を報告する。
候補を issue にすれば `/dev-loop` で開発を始められることを伝える。

## 開発ループの初期設定（任意）

GitHub の issue と PR を受け渡し場所にして、Muse（PM）と Claude Code（実装）で開発を回すための設定を行う。
**頼まれたときだけ行う**。この設定だけを頼まれた場合は、上の手順 1〜9 を飛ばしてここから始める。空でないリポジトリにも使える。

- 上の原則にかかわらず、**GitHub の設定を変える前に、毎回 `--dry-run` の結果を見せて了承を得る**。
- `/dev-loop` とは別の仕組みで、こちらは人がマージする。`/dev-loop` は PR を自分でマージするため、同じリポジトリで併用しない。
- トークン、個人のリポジトリ名、メールアドレスを、このスキルのファイルに書き込まない。

| ラベル      | 意味                                                                         |
| ----------- | ---------------------------------------------------------------------------- |
| `ready`     | 着手してよい issue。マージされて issue が閉じるまで付けたままにする          |
| `needs-fix` | 差し戻した PR。修正が終わったら外す                                          |
| `blocked`   | 人の判断待ち。AI は触らない                                                  |

### 1. 対象のリポジトリを確認する

対象の `OWNER/REPO` を確認する。現在のリポジトリから推定した場合も、ユーザーに確かめる。

### 2. CI のジョブ名を調べる

`.github/workflows/` と、直近の PR のチェック結果を照らし合わせる。

```bash
gh pr list --repo <OWNER/REPO> --state all --limit 5
gh pr checks <PR番号> --repo <OWNER/REPO>
```

- `--check` には、チェック結果に表示された名前をそのまま 1 つ渡す。**推測した名前を渡さない**。名前が違うと PR をマージできなくなる。
- CI が無いか、名前を確認できなければ、そう伝えて `--check` なしで進める。

### 3. dry-run の結果を見せる

スクリプトは、このスキルの `scripts/setup-dev-loop.sh` にある。

```bash
<このスキルのディレクトリ>/scripts/setup-dev-loop.sh <OWNER/REPO> [--check <ジョブ名>] --dry-run
```

結果を要約して見せる。実行すると**既定ブランチに直接 push できなくなる**ことも伝える。

### 4. 了承を得て実行する

了承を得たら、`--dry-run` だけを外して同じ引数で実行する。

| 終了コード | 対応                                                                                         |
| ---------- | -------------------------------------------------------------------------------------------- |
| 0          | 次へ進む                                                                                     |
| 2          | ブランチ保護だけが失敗している。理由を伝え、保護なしで続けるかをユーザーに確認する           |
| それ以外   | 途中で止まっている。エラーの内容を報告する                                                   |

### 5. 指示文を表示する

次の 3 つの雛形の `{{REPO}}` を `OWNER/REPO` に、`{{OWNER}}` を所有者の GitHub ユーザー名に置き換え、
そのまま貼り付けられる形で表示する。**対象リポジトリには書き込まない**。

| 雛形                                     | 用途                         |
| ---------------------------------------- | ---------------------------- |
| `templates/dev-loop/claude-implement.md` | Claude Code の実装用タスク   |
| `templates/dev-loop/claude-fix.md`       | Claude Code の修正用タスク   |
| `templates/dev-loop/muse-pm.md`          | Muse の定期タスク            |

所有者が組織の場合は、issue を作成するアカウントのユーザー名をユーザーに確認して `{{OWNER}}` に使う。

### 6. 手作業を案内する

次をチェックリストとして表示する。

- [ ] Claude の GitHub App を対象リポジトリに入れる: https://github.com/apps/claude
- [ ] https://claude.ai/code/routines で実装用タスクを作る。
      `claude-implement.md` の内容を使い、GitHub event の Issue、labeled で起動する
- [ ] 同じ画面で修正用タスクを作る。
      `claude-fix.md` の内容を使い、GitHub event の Pull request、labeled で起動する。Labels に `needs-fix` を含む条件で絞る
- [ ] Muse に GitHub をつなぎ、対象リポジトリだけを許可して、`muse-pm.md` の内容を定期タスクに登録する
- [ ] Muse の「常に許可」は、issue 作成、コメント、ラベル付けだけにする。マージと push には使わない

### 7. 試運転を案内する

小さなテスト用 issue を 1 件流し、着手、PR 作成、受け入れ確認、差し戻しが動くか確かめるよう案内する。
Muse の GitHub コネクターでラベルを付けられるかは**未確認**なので、最初に試してもらう。
