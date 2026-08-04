# arai60.ps1 - LeetCode練習会(arai60)の提出フローを自動化するスクリプト
#
# 使い方:
#   .\arai60.ps1 setup                                  # 初回のみ: GitHubにリポジトリを作成してプッシュ
#   .\arai60.ps1 new two-sum -Url https://leetcode.com/problems/two-sum/
#                                                        # 新しい問題を開始(ブランチ+テンプレ作成)
#   .\arai60.ps1 submit                                  # コミット→プッシュ→PR作成→URLをクリップボードへ
param(
    [Parameter(Position = 0, Mandatory = $true)]
    [ValidateSet('setup', 'new', 'submit')]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$Name,

    [string]$Url = ''
)

$ErrorActionPreference = 'Stop'
$RepoDir = $PSScriptRoot
Set-Location $RepoDir

function Assert-Gh {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        throw "GitHub CLI (gh) が見つかりません。新しいターミナルを開き直すか、winget install GitHub.cli を実行してください。"
    }
    gh auth status *> $null
    if ($LASTEXITCODE -ne 0) {
        throw "GitHubに未ログインです。先に「gh auth login」を実行してください(GitHub.com → HTTPS → ブラウザでログイン)。"
    }
}

switch ($Command) {

    'setup' {
        Assert-Gh
        $remote = git remote
        if ($remote -contains 'origin') {
            Write-Host "既にリモート(origin)が設定されています。setupは不要です。" -ForegroundColor Yellow
            break
        }
        $repoName = Split-Path $RepoDir -Leaf
        git add -A
        git commit -m "initial commit"
        gh repo create $repoName --public --source . --remote origin --push
        if ($LASTEXITCODE -ne 0) { throw "リポジトリ作成に失敗しました。" }
        Write-Host ""
        Write-Host "GitHubリポジトリを作成しました!" -ForegroundColor Green
        Write-Host "次にやること(1回だけ・手動):" -ForegroundColor Cyan
        Write-Host "  1. Discordで小田啓太さんにDMしてWebhook URLをもらう"
        Write-Host "  2. GitHubのリポジトリ → Settings → Webhooks → Add webhook"
        Write-Host "     - Payload URL: もらったURL + /github"
        Write-Host "     - Content type: application/json"
        Write-Host "     - イベント: Let me select individual events → Pull requests, Pull request reviews, Pull request review comments, Issue comments"
        gh repo view --web
    }

    'new' {
        if (-not $Name) { throw "問題名を指定してください。例: .\arai60.ps1 new two-sum -Url https://leetcode.com/problems/two-sum/" }
        # mainを最新にしてから問題名ブランチを作成
        git checkout main
        if (git remote) { git pull origin main }
        git checkout -b $Name
        New-Item -ItemType Directory -Force $Name | Out-Null
        $mdPath = Join-Path $Name "$Name.md"
        if (-not (Test-Path $mdPath)) {
            $template = @"
問題リンク: $Url

考えた解法

-
``````python
# ここにコードを書く
``````

わからなかったこと、気になったこと
-
"@
            [System.IO.File]::WriteAllText($mdPath, $template, (New-Object System.Text.UTF8Encoding($true)))
        }
        Write-Host ""
        Write-Host "ブランチ「$Name」を作成し、テンプレートを用意しました: $mdPath" -ForegroundColor Green
        Write-Host "コードと感想を書き終えたら「.\arai60.ps1 submit」を実行してください。"
        # エディタで開く(VS Codeがあれば)
        if (Get-Command code -ErrorAction SilentlyContinue) { code $mdPath }
        else { notepad $mdPath }
    }

    'submit' {
        $branch = (git rev-parse --abbrev-ref HEAD).Trim()
        if ($branch -eq 'main') { throw "mainブランチにいます。先に「.\arai60.ps1 new 問題名」で問題ブランチを作ってください。" }
        $mdPath = Join-Path $branch "$branch.md"
        if (-not (Test-Path $mdPath)) { throw "$mdPath が見つかりません。" }

        # mdファイルから問題リンクを取り出してPR説明欄に使う
        $link = (Select-String -Path $mdPath -Pattern 'https?://\S+' | Select-Object -First 1).Matches.Value
        if (-not $link) { $link = '' }

        git add $branch
        git commit -m $branch
        git push -u origin $branch
        if ($LASTEXITCODE -ne 0) { throw "プッシュに失敗しました。" }

        # ghにログイン済みならPRを自動作成、未ログインならブラウザでPR作成画面を開く
        $ghOk = $false
        if (Get-Command gh -ErrorAction SilentlyContinue) {
            gh auth status *> $null
            if ($LASTEXITCODE -eq 0) { $ghOk = $true }
        }

        if ($ghOk) {
            # base=main, compare=問題名ブランチ でPR作成(既存PRがあればそのURLを取得)
            $prUrl = gh pr create --base main --head $branch --title $branch --body "問題リンク: $link"
            if ($LASTEXITCODE -ne 0) {
                $prUrl = gh pr view $branch --json url --jq .url
            }
            $prUrl = "$prUrl".Trim()

            Set-Clipboard $prUrl
            Write-Host ""
            Write-Host "PRを作成しました: $prUrl" -ForegroundColor Green
            Write-Host "URLはクリップボードにコピー済みです。Discordの #レビュー依頼 に貼り付けて投稿してください。" -ForegroundColor Cyan
        }
        else {
            # フォールバック: PR作成画面をブラウザで開く(タイトル・説明は入力済み)
            $remoteUrl = (git remote get-url origin).Trim() -replace '\.git$', ''
            $body = [uri]::EscapeDataString("問題リンク: $link")
            $compareUrl = "$remoteUrl/compare/main...${branch}?expand=1&title=$branch&body=$body"
            Start-Process $compareUrl
            Write-Host ""
            Write-Host "ブラウザでPR作成画面を開きました。「Create pull request」を押してください。" -ForegroundColor Green
            Write-Host "作成後のPRのURLをDiscordの #レビュー依頼 に貼り付けて投稿してください。" -ForegroundColor Cyan
            Write-Host "(ヒント: 一度「gh auth login」でログインすれば、次回からPR作成も全自動になります)" -ForegroundColor DarkGray
        }
    }
}
