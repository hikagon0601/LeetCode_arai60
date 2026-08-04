# LeetCode_arai60

ソフトウェアエンジニアリング協会 LeetCode練習会(arai60)の提出用リポジトリ。

## 提出の流れ(`arai60.ps1` で自動化)

```powershell
# 1. 新しい問題を開始(mainから問題名ブランチを切り、テンプレートMDを作成してエディタで開く)
.\arai60.ps1 new 2.AddTwoNumbers -Url https://leetcode.com/problems/add-two-numbers/

# 2. 2.AddTwoNumbers/2.AddTwoNumbers.md にコードと感想を書く

# 3. 提出(コミット→プッシュ→PR作成。PRのURLがクリップボードにコピーされる)
.\arai60.ps1 submit

# 4. Discordの #レビュー依頼 にPRのURLを貼り付けて投稿
```

※ ブランチ名・フォルダ名は「番号.問題名」形式(例: `1.TwoSum`)。
