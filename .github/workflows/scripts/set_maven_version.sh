#!/bin/bash

# Safer Bash scripting options
# https://web.archive.org/web/20190329060125/https://vaneyckt.io/posts/safer_bash_scripting_with_set_euxo_pipefail/
set -o pipefail # Don't hide errors within pipes
set -o nounset  # Abort on unbound variable
set -o errexit  # Abort on nonzero exit status

# Function to log errors and exit
function error_exit {
	echo "Error: $1" >&2
	exit 1
}

# Check prerequisites
command -v git >/dev/null 2>&1 || error_exit "Git is not installed or not in PATH."
command -v python3 >/dev/null 2>&1 || error_exit "Python 3 is not installed or not in PATH."

echo 'Will change the version in pom.xml files...'

if [[ "$EVENT_NAME" == "pull_request" ]]; then
	BRANCH_NAME="PR_$HEAD_REF"
fi
echo "### Branch is $BRANCH_NAME"

# Replace `/` and `-` with `_` and remove any other unwanted characters
branch=$(echo "$BRANCH_NAME" | sed 's/[^a-zA-Z0-9]/_/g')
echo "### Cleaned branch is  $branch"
echo "BRANCH_NAME=$branch" >>"$GITHUB_OUTPUT"

# Read project coordinates directly from pom.xml (no Maven/JVM/network needed)
POM_VALUES=$(python3 - <<'PY_POM'
import re
import sys
import xml.etree.ElementTree as ET

try:
    root = ET.parse("pom.xml").getroot()
except Exception as exc:
    print(f"failed to parse pom.xml: {exc}", file=sys.stderr)
    sys.exit(1)


def text(el):
    return (el.text or "").strip()


def child(tag):
    el = root.find(f"{{*}}{tag}")
    return text(el) if el is not None else ""


props = {}
props_el = root.find("{*}properties")
if props_el is not None:
    for el in props_el:
        props[el.tag.split("}")[-1]] = text(el)


def resolve(value):
    return re.sub(r"\$\{([^}]+)\}", lambda m: props.get(m.group(1), m.group(0)), value)


parent = root.find("{*}parent")
version = resolve(child("version"))
if not version and parent is not None:
    pv = parent.find("{*}version")
    if pv is not None:
        version = resolve(text(pv))
groupId = resolve(child("groupId"))
if not groupId and parent is not None:
    pg = parent.find("{*}groupId")
    if pg is not None:
        groupId = resolve(text(pg))
artifactId = resolve(child("artifactId"))
organization = ""
org_el = root.find("{*}organization")
if org_el is not None:
    n = org_el.find("{*}name")
    if n is not None:
        organization = resolve(text(n))

if not version:
    print("pom.xml: missing project version", file=sys.stderr)
    sys.exit(1)
if not artifactId:
    print("pom.xml: missing project artifactId", file=sys.stderr)
    sys.exit(1)
if not groupId:
    print("pom.xml: missing project groupId", file=sys.stderr)
    sys.exit(1)

print(version)
print(artifactId)
print(groupId)
print(organization)
PY_POM
) || error_exit "Failed to read Maven coordinates from pom.xml"

MVN_VERSION=$(printf '%s\n' "$POM_VALUES" | sed -n '1p')
ARTIFACT_ID=$(printf '%s\n' "$POM_VALUES" | sed -n '2p')
GROUP_ID=$(printf '%s\n' "$POM_VALUES" | sed -n '3p')
ORGANIZATION=$(printf '%s\n' "$POM_VALUES" | sed -n '4p')

# Log to GitHub Actions output
echo "MVN_VERSION=$MVN_VERSION" >>"$GITHUB_OUTPUT"
echo "ARTIFACT_ID=$ARTIFACT_ID" >>"$GITHUB_OUTPUT"
echo "GROUP_ID=$GROUP_ID" >>"$GITHUB_OUTPUT"
echo "ORGANIZATION=$ORGANIZATION" >>"$GITHUB_OUTPUT"
echo "### Current version is: $MVN_VERSION"

# Extract version parts
suffix=$(echo "$MVN_VERSION" | cut -d '-' -f 2 || true)
prefix=$(echo "$MVN_VERSION" | cut -d '-' -f 1 || true)
echo "### Suffix is: $suffix"
echo "### Prefix is: $prefix"

# Build new version
if [[ "$branch" != "master" ]] && [[ "$branch" != "main" ]]; then
	# Calculate available length for branch name
	available_length=$((63 - ${#prefix} - ${#suffix} - 2)) # 2 for the separators

	# Truncate branch name if necessary
	truncated_branch=$(echo "$branch" | cut -c1-$available_length)

	NEW_MAVEN_VERSION="${prefix}_${truncated_branch}-${suffix}"
else
	NEW_MAVEN_VERSION=$MVN_VERSION
fi

# Log new version
echo "BRANCH_MVN_VERSION=$NEW_MAVEN_VERSION" >>"$GITHUB_OUTPUT"
echo "### Changed version in pom.xml files to $NEW_MAVEN_VERSION"
