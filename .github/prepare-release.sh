#!/usr/bin/env bash
# Point the BigWigs packager at a version tag without the leading v, and write
# CHANGELOG.md from the GitHub release notes or the annotated tag message.
set -euo pipefail

if [[ $# -ne 1 ]]; then
	echo "usage: prepare-release.sh <tag>" >&2
	exit 1
fi

tag="$1"
if [[ ! "$tag" =~ ^v[0-9] ]] || [[ "$tag" == *[/\\]* ]] || [[ "$tag" == *..* ]]; then
	echo "Tag '$tag' must look like v0.4.2." >&2
	exit 1
fi

version="${tag#v}"
repo_root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
cd "$repo_root"

tag_commit=$(git rev-parse "$tag^{}")
head_commit=$(git rev-parse HEAD)
if [[ "$tag_commit" != "$head_commit" ]]; then
	echo "Tag $tag is not checked out (tag $tag_commit, HEAD $head_commit)." >&2
	exit 1
fi

mismatch=0
for toc in SuicideKingsForever.toc SuicideKingsForever_Camelot.toc SuicideKingsForever_Mainline.toc; do
	found=$(awk -F': ' '/^## Version:/ { gsub(/\r/, "", $2); print $2; exit }' "$toc")
	if [[ "$found" != "$version" ]]; then
		echo "$toc has ## Version: ${found:-<missing>}, expected $version" >&2
		mismatch=1
	fi
done
if [[ "$mismatch" -ne 0 ]]; then
	exit 1
fi

notes=""
repo_args=()
if [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
	repo_args=(--repo "$GITHUB_REPOSITORY")
fi
if command -v gh >/dev/null 2>&1; then
	if gh release view "$tag" "${repo_args[@]}" --json body --jq .body > /tmp/skf-release-body.txt 2>/dev/null; then
		notes=$(cat /tmp/skf-release-body.txt)
	fi
fi
if [[ "$notes" == "null" ]]; then
	notes=""
fi
# Annotated tag message. A lightweight tag has no message; %(contents) would
# repeat the commit, including trailers.
if [[ -z "${notes//[[:space:]]/}" && "$(git cat-file -t "$tag")" == "tag" ]]; then
	notes=$(git for-each-ref "refs/tags/${tag}" --format='%(contents)')
fi
if [[ -z "${notes//[[:space:]]/}" ]]; then
	notes=$(git log -1 --format='%s%n%n%b' "$tag" | sed '/^[A-Za-z][A-Za-z-]*-by: /d')
fi
if [[ -z "${notes//[[:space:]]/}" ]]; then
	echo "No changelog for $tag." >&2
	exit 1
fi
printf '%s\n' "$notes" > "$repo_root/CHANGELOG.md"

# The packager uses the git tag as the version and would name the release
# after v0.4.2. A local tag without the v keeps the zip name
# SuicideKingsForever-0.4.2.zip. Nothing here is pushed.
git tag -d "$tag" >/dev/null 2>&1 || true
while read -r other; do
	if [[ -n "$other" && "$other" != "$version" ]]; then
		git tag -d "$other" >/dev/null
	fi
done < <(git tag --points-at HEAD)
git tag -f "$version" HEAD >/dev/null

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
	{
		echo "tag=$tag"
		echo "version=$version"
	} >> "$GITHUB_OUTPUT"
fi

echo "Release $tag as $version"
