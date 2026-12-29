---
name: project-setup
description: >-
  空の GitHub リポジトリをクローンした直後に、プロジェクトの初期設定をまとめて行う。空コミット、private_docs/ の作成、
  .gitignore、LICENSE、README、CLAUDE.md、GitHub テンプレート、CI、コードの骨組みまでを用意して PR をマージする。
  「プロジェクトをセットアップして」「リポジトリの初期設定をして」と言われたとき、または /project-setup コマンドから起動する。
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
