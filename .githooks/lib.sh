# Shared rules for the privacy hooks. Commits carry a name only: the email is empty.
# GitHub's own noreply addresses are allowed so commits made on github.com still pass.

# An email is allowed when it is empty or a GitHub noreply address.
email_allowed() {
  case "$1" in
    "") return 0 ;;
    noreply@github.com) return 0 ;;
    *@users.noreply.github.com) return 0 ;;
    *) return 1 ;;
  esac
}

# Any address-like text inside a commit message.
EMAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'

# Lines that credit someone else (co-authors, sign-offs, tool attribution).
ATTRIBUTION_RE='^(Co-Authored-By|Co-authored-by|Signed-off-by|Signed-Off-By|Reviewed-by|Helped-by|Reported-by):|Generated with|🤖'

fail() {
  echo "" >&2
  echo "✖ git privacy: $1" >&2
  echo "  Fix: run 'make git-privacy' (or scripts/git-privacy-setup.sh) once in this repo." >&2
  echo "" >&2
  exit 1
}
