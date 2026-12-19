#!/usr/bin/env sh

####
## Note: this is a special script that is designed to run stand-alone
##        (no location on local file-system) and on unprepared unix machine.
####

WorkspaceBootstrap() {
	bash -ec 'bash -e <(
		url="https://raw.githubusercontent.com/myx/myx.distro-.local/refs/heads/main/sh-scripts/workspace-install.sh"
		command -v curl >/dev/null 2>&1 && curl -fsSL "$url" && exit 0
		command -v fetch >/dev/null 2>&1 && fetch -q -o - "$url" && exit 0
		command -v wget >/dev/null 2>&1 && wget -qO- "$url" && exit 0
		echo "\342\233\224 ERROR: need curl, fetch or wget" >&2; exit 1
	) "$@"' -- "$@"
}

WorkspaceBootstrap --force --git-clone --config-stdin \
<<'WORKSPACE_CONFIG'

    ## Workspace config for: myx/util.repository-myx, a source workspace ##

    # The workspace holds the myx namespace and the foreign namespaces its projects require.
        source root myx
        source root lib

    # The umbrella project itself, then the tooling the source subsystem runs on.
        source pull myx/util.repository-myx:master:git@github.com:myx/util.repository-myx.git

    # The tooling origin is a line in the console, not an open choice. The console reads
    # `.local`, `source`, or an absolute path to a workspace's `.local` or `source`, so the
    # path is written in full: a bare workspace name would fall back to `.local` silently.
        source exec Source DistroSourceTools --system-config-option --upsert MDLT_CONSOLE_ORIGIN /Users/myx/Workspaces/ws-myx-devops/source

    # The source subsystem answers once.
        source exec env | grep MD ; echo '👋 Source Hello!'
        deploy exec env | grep MD ; echo '👋 Deploy Hello!'

    # The list is the definition of the tree. A fresh clone holds the tooling only, so the index
    # cannot select the namespace's own projects yet. The rows are read from the list by name and
    # a row whose repository does not resolve is skipped with its url named, so the rest still pull.
        source exec test -s "$MMDAPP/source/myx/util.repository-myx/sh-data/repository/remotes-list-myx.txt" || { echo "⛔ ERROR: workspace-install: no remotes-list-myx.txt in myx/util.repository-myx" >&2 ; exit 1 ; }
        source exec rowsGiven=$( while read -r rowPath rowUrl rowBranch ; do [ -n "$rowPath" ] || continue ; [ "${rowPath#\#}" = "$rowPath" ] || continue ; if GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o ConnectTimeout=15 -o BatchMode=yes}" git ls-remote "$rowUrl" </dev/null >/dev/null 2>&1 ; then echo "${rowPath%/} $rowUrl${rowBranch:+ $rowBranch}" ; else echo "🙋 WARNING: workspace-install: skipping ${rowPath%/}: ${rowUrl} does not resolve" >&2 ; fi ; done < "$MMDAPP/source/myx/util.repository-myx/sh-data/repository/remotes-list-myx.txt" )
        source exec test -n "$rowsGiven" || { echo "⛔ ERROR: workspace-install: none of the rows in remotes-list-myx.txt resolves" >&2 ; exit 1 ; }
        source exec printf "%s\n" "$rowsGiven" | Distro DistroImageSync --execute-from-stdin-repo-list

    # The projects just pulled are not in the index until it is ingested.
        source exec Distro DistroSourcePrepare --ingest-distro-index-from-source

WORKSPACE_CONFIG
