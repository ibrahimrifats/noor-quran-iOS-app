# Contributing

Thank you for helping Noor. Please read `AGENTS.md` (also for humans: the rules
apply to everyone) and `INVARIANTS.md` first.

## Your email stays private

This is a public repo, and scrapers harvest emails from commit history for
spam and marketing. So **no email is ever published here**, not even the
maintainer's. Commits show your name only.

1. **Once per clone:** `make setup`. Commits from this clone become
   `Your Name <>`, and local hooks stop an email from slipping in.
2. Or use your GitHub noreply address (GitHub → Settings → Emails →
   "Keep my email addresses private"), e.g.
   `git config user.email "12345+you@users.noreply.github.com"`.
3. Don't add `Co-authored-by:`, `Signed-off-by:` or any email to commit
   messages, PR titles or descriptions.

The **Commit privacy** check fails a pull request that contains an email.
To fix it:

```sh
make setup
git rebase --exec 'git commit --amend --reset-author --no-edit' origin/main
git push --force-with-lease
```

Pull requests are rebase-merged: the commits you push are exactly the ones
that land on `main`, so they must pass this check.

## Workflow

- Open an issue first for anything non-trivial.
- `make check` must pass before you open a pull request.
- Keep changes focused; explain the why in the description.
