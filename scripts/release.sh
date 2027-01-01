#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PACKAGE_FILE="${PROJECT_ROOT}/package.blood"
MAIN_FILE="${PROJECT_ROOT}/main.blood"

usage() {
    cat >&2 <<USAGE
Usage: $(basename "$0") <version|patch|minor|major> [--remote <name>] [--force] [--no-push]

Bumps the version in package.blood and main.blood, runs blood check and blood test,
commits the change, creates an annotated tag, and pushes both the commit and the tag
to trigger the release workflow.

Arguments:
  <version>       Explicit version string. "v" prefix is optional (e.g. 1.9.5 or v1.9.5).
  patch|minor|major
                  Bump the matching component of the current version.

Options:
  --remote <name> Remote to push to (default: origin).
  --force         Overwrite the tag locally and remotely if it already exists.
  --no-push       Commit and tag locally but skip pushing.

Examples:
  $(basename "$0") 1.9.5           # set to 1.9.5
  $(basename "$0") patch           # 1.9.4 -> 1.9.5
  $(basename "$0") minor           # 1.9.4 -> 1.10.0
  $(basename "$0") major           # 1.9.4 -> 2.0.0
USAGE
    exit "${1:-1}"
}

read_version() {
    sed -nE 's/^ *version: "([^"]+)".*/\1/p' "$PACKAGE_FILE"
}

# sed -i differs between GNU and BSD, so go through a temporary file.
replace() {
    local file="$1" expr="$2" tmp
    tmp="$(mktemp)"
    sed -E "$expr" "$file" >"$tmp"
    cat "$tmp" >"$file"
    rm -f "$tmp"
}

bump_version() {
    local component="$1" base="$2"
    local stripped="${base#v}"
    if [[ ! "$stripped" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
        echo "Current version '${base}' is not MAJOR.MINOR.PATCH; cannot bump." >&2
        exit 1
    fi
    local major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}"
    case "$component" in
        major) major=$((major + 1)); minor=0; patch=0 ;;
        minor) minor=$((minor + 1)); patch=0 ;;
        patch) patch=$((patch + 1)) ;;
    esac
    printf '%s.%s.%s' "$major" "$minor" "$patch"
}

version=""
remote="origin"
force=0
push=1

while (($#)); do
    case "$1" in
        -h|--help) usage 0 ;;
        --remote)
            [[ $# -ge 2 ]] || usage
            remote="$2"
            shift 2
            ;;
        --force) force=1; shift ;;
        --no-push) push=0; shift ;;
        -*) echo "Unknown option: $1" >&2; usage ;;
        *)
            if [[ -n "$version" ]]; then
                echo "Unexpected argument: $1" >&2
                usage
            fi
            version="$1"
            shift
            ;;
    esac
done

[[ -n "$version" ]] || usage

cd "$PROJECT_ROOT"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
    echo "Not inside a git repository." >&2
    exit 1
fi

current_version="$(read_version)"

case "$version" in
    patch|minor|major)
        bumped="$(bump_version "$version" "$current_version")"
        echo "Bumping ${version} from ${current_version} -> ${bumped}"
        version="$bumped"
        ;;
esac

version="${version#v}"
tag="v${version}"

if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Invalid version: ${version} (must be MAJOR.MINOR.PATCH)" >&2
    exit 1
fi

if ! git remote get-url "$remote" >/dev/null 2>&1; then
    echo "Remote '${remote}' is not configured." >&2
    exit 1
fi

branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$branch" == HEAD ]]; then
    echo "HEAD is detached. Check out a branch first." >&2
    exit 1
fi

if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "Working tree has uncommitted changes. Commit or stash them first." >&2
    exit 1
fi

tag_exists_local=0
if git rev-parse --verify --quiet "refs/tags/${tag}" >/dev/null; then
    tag_exists_local=1
fi

tag_exists_remote=0
if git ls-remote --tags --exit-code "$remote" "refs/tags/${tag}" >/dev/null 2>&1; then
    tag_exists_remote=1
fi

if (( tag_exists_local || tag_exists_remote )) && (( !force )); then
    echo "Tag ${tag} already exists (local=${tag_exists_local}, remote=${tag_exists_remote}). Use --force to overwrite." >&2
    exit 1
fi

# Undo the version bump if anything fails before it is committed.
trap 'git checkout --quiet -- "$PACKAGE_FILE" "$MAIN_FILE"' EXIT

echo "Updating version: ${current_version} -> ${version}"
replace "$PACKAGE_FILE" "s/^( *version: )\"[^\"]*\"/\1\"${version}\"/"
replace "$MAIN_FILE" "s/^(pub const VERSION: str = )\"[^\"]*\"/\1\"${version}\"/"

if ! grep -q "^pub const VERSION: str = \"${version}\"" "$MAIN_FILE"; then
    echo "Could not set VERSION in main.blood." >&2
    exit 1
fi

blood check
blood test

# Nothing to commit when re-releasing the current version.
if ! git diff --quiet -- "$PACKAGE_FILE" "$MAIN_FILE"; then
    git add "$PACKAGE_FILE" "$MAIN_FILE"
    git commit -m "chore: bump version to ${version}"
    echo "Committed $(git rev-parse --short HEAD) on ${branch}"
fi
trap - EXIT

if (( tag_exists_local )); then
    git tag -d "$tag" >/dev/null
fi
git tag -a "$tag" -m "Release ${tag}"
echo "Tagged ${tag}"

if (( ! push )); then
    echo "Skipping push (--no-push). Branch and tag created locally."
    exit 0
fi

echo "Pushing ${branch} to ${remote}..."
git push "$remote" "$branch"

echo "Pushing ${tag} to ${remote}..."
push_tag_args=("$remote" "refs/tags/${tag}")
if (( force )); then
    push_tag_args=("--force" "${push_tag_args[@]}")
fi
git push "${push_tag_args[@]}"

repo_url="$(git remote get-url "$remote" 2>/dev/null | sed -E 's#^git@github\.com:#https://github.com/#; s#\.git$##')"
if [[ "$repo_url" == https://github.com/* ]]; then
    echo "Actions:  ${repo_url}/actions"
    echo "Releases: ${repo_url}/releases"
fi
