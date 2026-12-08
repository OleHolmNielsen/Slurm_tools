#!/usr/bin/env bash
#
# Test the job_submit.lua plugin by submitting jobs with sbatch and checking
# whether slurmctld accepts or rejects them as expected.
#
# All batch jobs are submitted with --hold, so they will never run,
# and every job submitted by this script is cancelled when the script exits.
#
# Usage: test_job_submit.sh [-l] [-i] [-v] [-f job_submit.lua] [-h]
#   -l  Only list the partitions and check them against job_submit.lua (no jobs are submitted)
#   -i  Also run interactive tests with salloc/srun (these may allocate nodes briefly)
#   -v  Verbose: print the sbatch output for every test (default: only for failed tests)
#   -f  The job_submit.lua file with the "partitions" table
#       (default: job_submit.lua next to this script, otherwise /etc/slurm/job_submit.lua)
#   -h  Print this help
#
# The partition names are taken from "scontrol show partitions", and each partition is matched
# with the "partitions" table in job_submit.lua, where a name such as "xeon24" is a pattern
# that begins the partition names (xeon24el9, xeon24el9_512, ...).
# For each kind of test the script selects a partition which is UP and usable by your account.
#
# Environment variables may override the automatic choices, for example:
#   ACCOUNT=camdvip P_GPU=a100el9 ./test_job_submit.sh
# Variables: ACCOUNT P_CPU P_WHOLE P_BIG P_BIGMEM P_GPU P_GPU2 GPU_TYPE P_SMALLMEM P_SMALLMEM_BIG MAX_MEM_PER_GPU
#            BIGMEM_PATTERN (xeon32) BIGMEM_MIN_MEM (700000 MB) INTERACTIVE_MAX_TIME (240 minutes)
# P_SMALLMEM, P_SMALLMEM_BIG and MAX_MEM_PER_GPU (MB) default to small_mem_partition, big_mem_partition
# and max_mem_per_gpu in job_submit.lua (the --mem limit per GPU in the GPU partition with 192 GB nodes).
#
# NOTE: Run this script as a normal user: job_submit.lua does not check any jobs submitted by root.

# Policy values which must match job_submit.lua
BIGMEM_PATTERN=${BIGMEM_PATTERN:-xeon32}		# check_big_memory() applies to these partitions
BIGMEM_MIN_MEM=${BIGMEM_MIN_MEM:-700000}		# min_mem_per_node in check_big_memory() (MB)
INTERACTIVE_MAX_TIME=${INTERACTIVE_MAX_TIME:-240}	# interactive_max_time (minutes)

JOB_NAME="test_job_submit"
LIST_ONLY=0
INTERACTIVE=0
VERBOSE=0
LUA_FILE=""

usage() {
	sed -n '3,29p' "$0" | sed 's/^# \{0,1\}//'
	exit "${1:-0}"
}

while getopts "livf:h" opt; do
	case $opt in
		l) LIST_ONLY=1 ;;
		i) INTERACTIVE=1 ;;
		v) VERBOSE=1 ;;
		f) LUA_FILE=$OPTARG ;;
		h) usage 0 ;;
		*) usage 1 ;;
	esac
done

if [ "$(id -u)" -eq 0 ]; then
	echo "ERROR: Do not run this script as root: job_submit.lua does not check jobs submitted by root" >&2
	exit 1
fi

#
# Read the "partitions" table from job_submit.lua
#
if [ -z "$LUA_FILE" ]; then
	LUA_FILE="$(dirname "$0")/job_submit.lua"
	[ -f "$LUA_FILE" ] || LUA_FILE=/etc/slurm/job_submit.lua
fi
if [ ! -f "$LUA_FILE" ]; then
	echo "ERROR: Cannot find the file $LUA_FILE" >&2
	exit 1
fi
# Each line of PATTERNS is: "pattern numcores entirenode num_gpus"
mapfile -t PATTERNS < <(sed -En '/^(local )?partitions *= *\{/,/^\}/p' "$LUA_FILE" | grep -v '^[[:space:]]*--' |
	sed -En 's/.*partition="([^"]+)".*numcores=([0-9]+).*entirenode=([0-9]+).*num_gpus=([0-9]+).*/\1 \2 \3 \4/p')
if [ ${#PATTERNS[@]} -eq 0 ]; then
	echo "ERROR: No partitions table found in $LUA_FILE" >&2
	exit 1
fi

# Print the value of a numeric setting such as "local maxargc=10" or "local max_mem_per_gpu=40*1024"
# (a product of integers) in job_submit.lua
lua_setting() {
	local value
	value=$(sed -En "s/^[[:space:]]*(local[[:space:]]+)?$1[[:space:]]*=[[:space:]]*([0-9]+([[:space:]]*\*[[:space:]]*[0-9]+)*).*/\2/p" \
		"$LUA_FILE" | head -1)
	[ -n "$value" ] && echo $((value))
}
# Print the value of a string setting such as 'local small_mem_partition="sm3090el9"' in job_submit.lua
lua_string() {
	sed -En "s/^[[:space:]]*(local[[:space:]]+)?$1[[:space:]]*=[[:space:]]*\"([^\"]*)\".*/\2/p" "$LUA_FILE" | head -1
}
# Limits of the job script arguments in check_arg_list()
MAXARGC=$(lua_setting maxargc)
MAXARGLEN=$(lua_setting maxarglen)
# The --mem limit per GPU in the partition with 192 GB nodes in check_gpus()
SMALLMEM_PARTITION=$(lua_string small_mem_partition)
SMALLMEM_BIG_PARTITION=$(lua_string big_mem_partition)
MAX_MEM_PER_GPU=${MAX_MEM_PER_GPU:-$(lua_setting max_mem_per_gpu)}

# Print "pattern numcores entirenode num_gpus" for a partition name (the first pattern which begins the name,
# as in find_partition() in job_submit.lua), or return 1 if the partition is not listed in job_submit.lua
pattern_of() {
	local line
	for line in "${PATTERNS[@]}"; do
		if [[ $1 == "${line%% *}"* ]]; then
			echo "$line"
			return 0
		fi
	done
	return 1
}

#
# Read the partitions from slurmctld
#
declare -A STATE ALLOW_ACCOUNTS ALLOW_GROUPS DENY_ACCOUNTS
ALL_PARTITIONS=()
while read -r line; do
	name=$(grep -oP 'PartitionName=\K[^ ]+' <<< "$line")
	[ -z "$name" ] && continue
	ALL_PARTITIONS+=("$name")
	STATE[$name]=$(grep -oP ' State=\K[^ ]+' <<< "$line")
	ALLOW_ACCOUNTS[$name]=$(grep -oP 'AllowAccounts=\K[^ ]+' <<< "$line")
	ALLOW_GROUPS[$name]=$(grep -oP 'AllowGroups=\K[^ ]+' <<< "$line")
	DENY_ACCOUNTS[$name]=$(grep -oP 'DenyAccounts=\K[^ ]+' <<< "$line")
done < <(scontrol show partitions --oneliner)
if [ ${#ALL_PARTITIONS[@]} -eq 0 ]; then
	echo "ERROR: No partitions found by: scontrol show partitions" >&2
	exit 1
fi

# Is the comma separated list $1 equal to ALL or does it contain any of the words in $2?
in_list() {
	local word
	[ "$1" = ALL ] && return 0
	for word in $2; do
		[[ ",$1," == *",$word,"* ]] && return 0
	done
	return 1
}

MY_GROUPS=$(id -Gn)
MY_ACCOUNTS=$(sacctmgr -nP show assoc user="$USER" format=account 2>/dev/null | sort -u)
DEFAULT_ACCOUNT=$(sacctmgr -nP show user "$USER" format=defaultaccount 2>/dev/null)
CLUSTER=$(scontrol show config | grep -oP '^ClusterName\s*=\s*\K\S+')

# The account hierarchy: PARENT[account]=parent account (from the account associations without a user)
declare -A PARENT
while IFS='|' read -r acct user parent; do
	[ -z "$user" ] && [ -n "$parent" ] && PARENT[$acct]=$parent
done < <(sacctmgr -nP show assoc ${CLUSTER:+cluster="$CLUSTER"} format=account,user,parentname 2>/dev/null)

# Print the account $1 and all of its parent accounts up to root (for example "camdvip camd fysik ... root")
account_ancestors() {
	local acct=$1 n=0
	while [ -n "$acct" ] && [ $n -lt 50 ]; do	# n is a guard against loops in the hierarchy
		echo -n "$acct "
		acct=${PARENT[$acct]}
		n=$((n + 1))
	done
}

# Can we submit jobs to partition $1 using account $2?
# AllowAccounts and DenyAccounts are hierarchical: an account listed there includes all of its subaccounts,
# so we check the account itself as well as all of its parent accounts.
usable() {
	local p=$1 accts
	accts=$(account_ancestors "$2")
	[ "${STATE[$p]}" = UP ] || return 1
	in_list "${ALLOW_GROUPS[$p]:-ALL}" "$MY_GROUPS" || return 1
	in_list "${ALLOW_ACCOUNTS[$p]:-ALL}" "$accts" || return 1
	[ -n "${DENY_ACCOUNTS[$p]}" ] && in_list "${DENY_ACCOUNTS[$p]}" "$accts" && return 1
	return 0
}

# Number of GPU partitions usable by account $1
count_gpu_partitions() {
	local p n=0 pat cores whole gpus
	for p in "${ALL_PARTITIONS[@]}"; do
		line=$(pattern_of "$p") || continue
		read -r pat cores whole gpus <<< "$line"
		[ "${gpus:-0}" -gt 0 ] && usable "$p" "$1" && n=$((n + 1))
	done
	echo $n
}

# Choose the account: the default account, unless another of our accounts can use more GPU partitions
if [ -z "$ACCOUNT" ]; then
	ACCOUNT=$DEFAULT_ACCOUNT
	best=$(count_gpu_partitions "$ACCOUNT")
	for acct in $MY_ACCOUNTS; do
		n=$(count_gpu_partitions "$acct")
		if [ "$n" -gt "$best" ]; then
			ACCOUNT=$acct
			best=$n
		fi
	done
fi

#
# Select a partition for each kind of test, preferring the shortest partition name
# (for example xeon24el9 rather than xeon24el9_test).  Environment variables override these choices.
#
shorter() { [ -z "$1" ] || [ ${#2} -lt ${#1} ]; }
cpu="" whole="" big="" big_cores=0 bigmem="" gpu="" gpu2=""
# First the partial-node CPU partition, which defines C_CPU
for p in "${ALL_PARTITIONS[@]}"; do
	line=$(pattern_of "$p") || continue
	read -r pat cores ent gpus <<< "$line"
	usable "$p" "$ACCOUNT" || continue
	if [ "$gpus" -eq 0 ] && [ "$ent" -eq 0 ] && [[ $p != "$BIGMEM_PATTERN"* ]]; then
		shorter "$cpu" "$p" && cpu=$p
	fi
done
P_CPU=${P_CPU:-$cpu}
read -r _ C_CPU _ _ <<< "$(pattern_of "$P_CPU")"
for p in "${ALL_PARTITIONS[@]}"; do
	line=$(pattern_of "$p") || continue
	read -r pat cores ent gpus <<< "$line"
	usable "$p" "$ACCOUNT" || continue
	if [ "$gpus" -gt 0 ]; then
		shorter "$gpu" "$p" && gpu=$p
	elif [[ $p == "$BIGMEM_PATTERN"* ]]; then
		shorter "$bigmem" "$p" && bigmem=$p
	else
		if [ "$ent" -eq 1 ]; then
			shorter "$whole" "$p" && whole=$p
		fi
		# A CPU partition with more cores per node than P_CPU (the most cores, then the shortest name)
		if [ "$cores" -gt $((C_CPU + 1)) ]; then
			if [ "$cores" -gt "$big_cores" ] || { [ "$cores" -eq "$big_cores" ] && shorter "$big" "$p"; }; then
				big=$p
				big_cores=$cores
			fi
		fi
	fi
done
# A second GPU partition: preferably with a different pattern than P_GPU, otherwise any other GPU partition
gpu_pat=$(pattern_of "${P_GPU:-$gpu}" | cut -d' ' -f1)
gpu2_other=""
for p in "${ALL_PARTITIONS[@]}"; do
	line=$(pattern_of "$p") || continue
	read -r pat cores ent gpus <<< "$line"
	[ "$gpus" -gt 0 ] && [ "$p" != "${P_GPU:-$gpu}" ] && usable "$p" "$ACCOUNT" || continue
	if [ "$pat" != "$gpu_pat" ]; then
		shorter "$gpu2" "$p" && gpu2=$p
	else
		shorter "$gpu2_other" "$p" && gpu2_other=$p
	fi
done
gpu2=${gpu2:-$gpu2_other}
P_WHOLE=${P_WHOLE:-$whole}
P_BIG=${P_BIG:-$big}
P_BIGMEM=${P_BIGMEM:-$bigmem}
P_GPU=${P_GPU:-$gpu}
P_GPU2=${P_GPU2:-$gpu2}
# The partition with 192 GB nodes and the partition with 768 GB nodes (only if they exist and are usable)
P_SMALLMEM=${P_SMALLMEM-$SMALLMEM_PARTITION}
P_SMALLMEM_BIG=${P_SMALLMEM_BIG-$SMALLMEM_BIG_PARTITION}
[ -n "$P_SMALLMEM" ] && ! usable "$P_SMALLMEM" "$ACCOUNT" && P_SMALLMEM=""
[ -n "$P_SMALLMEM_BIG" ] && ! usable "$P_SMALLMEM_BIG" "$ACCOUNT" && P_SMALLMEM_BIG=""
[ -z "$MAX_MEM_PER_GPU" ] && P_SMALLMEM=""
read -r _ C_WHOLE _ _ <<< "$(pattern_of "$P_WHOLE")"
read -r _ C_BIGMEM _ _ <<< "$(pattern_of "$P_BIGMEM")"
read -r _ C_GPU _ G_GPU <<< "$(pattern_of "$P_GPU")"
# A GPU type (such as A100 in "gpu:A100:4(S:0-1)") from the GRES of the P_GPU nodes
if [ -z "${GPU_TYPE+set}" ] && [ -n "$P_GPU" ]; then
	GPU_TYPE=$(sinfo -h -p "$P_GPU" -o %G | sed -En 's/.*gpu:([A-Za-z][^:,(]*):[0-9].*/\1/p' | head -1)
fi

#
# Test framework
#
TMPDIR_TEST=$(mktemp -d)
SCRIPT="$TMPDIR_TEST/job.sh"
printf '#!/bin/bash\nhostname\n' > "$SCRIPT"
STDERR="$TMPDIR_TEST/stderr"
: > "$STDERR"

JOBS=()		# Job IDs submitted by this script
TEST_NO=0	# Test number: job names are ${JOB_NAME}_${TEST_NO} so that slurmctld.log lines can be identified
REJECTED=()	# "number|job name|description" of the tests where a job was rejected as expected
NPASS=0
NFAIL=0
NSKIP=0
NWARN=0

cleanup() {
	if [ ${#JOBS[@]} -gt 0 ]; then
		scancel "${JOBS[@]}" 2>/dev/null
	fi
	if [ $INTERACTIVE -eq 1 ]; then
		scancel --user="$USER" --name="${JOB_NAME}_interactive" 2>/dev/null
	fi
	rm -rf "$TMPDIR_TEST"
}
trap cleanup EXIT

pass() {
	NPASS=$((NPASS + 1))
	echo "PASS: $1"
	[ $VERBOSE -eq 1 ] && sed 's/^/      | /' "$STDERR"
}

fail() {
	NFAIL=$((NFAIL + 1))
	echo "FAIL: $1"
	sed 's/^/      | /' "$STDERR"
}

warn() {
	NWARN=$((NWARN + 1))
	echo "WARNING: $1"
	sed 's/^/      | /' "$STDERR"
}

skip() {
	NSKIP=$((NSKIP + 1))
	echo "SKIP: $1"
}

# Usage: have "description" VARIABLE... returns 1 (and prints SKIP) if any of the variables is empty
have() {
	local desc=$1 var
	shift
	for var in "$@"; do
		if [ -z "${!var}" ]; then
			skip "$desc (no partition for $var)"
			return 1
		fi
	done
	return 0
}

# Start a new numbered test
next_test() {
	TEST_NO=$((TEST_NO + 1))
	: > "$STDERR"
}

# Submit a held job.  Usage: submit [sbatch options...] [-- script arguments...]
# Sets RC (sbatch exit code), JOBID (empty if the job was rejected) and NAME (the job name used).
submit() {
	local opts=() args=()
	NAME="${JOB_NAME}_${TEST_NO}"
	while [ $# -gt 0 ]; do
		if [ "$1" = "--" ]; then
			shift
			args=("$@")
			break
		fi
		case $1 in
			-J) NAME=$2 ;;			# The test gives its own job name
			--job-name=*) NAME=${1#*=} ;;
		esac
		opts+=("$1")
		shift
	done
	local out
	# Our job name is given first, so that a -J option in the test overrides it
	out=$(sbatch --hold --parsable --job-name="${JOB_NAME}_${TEST_NO}" ${ACCOUNT:+--account="$ACCOUNT"} \
		"${opts[@]}" "$SCRIPT" "${args[@]}" 2>"$STDERR")
	RC=$?
	JOBID=""
	if [ $RC -eq 0 ]; then
		JOBID=${out%%;*}	# --parsable prints "jobid" or "jobid;cluster"
		JOBS+=("$JOBID")
		echo "(job $JOBID)" >> "$STDERR"
	fi
}

# Usage: expect accept|reject "description" [sbatch options...] [-- script arguments...]
expect() {
	local want=$1 desc="$2"
	shift 2
	next_test
	submit "$@"
	if { [ "$want" = accept ] && [ $RC -eq 0 ]; } || { [ "$want" = reject ] && [ $RC -ne 0 ]; }; then
		pass "[$TEST_NO] $desc"
		[ "$want" = reject ] && REJECTED+=("$TEST_NO|$NAME|$desc")
	else
		fail "[$TEST_NO] $desc (expected $want, sbatch exit code $RC)"
	fi
}

# Usage: expect_nodes N "description" [sbatch options...]
# The job must be accepted with exactly N nodes
expect_nodes() {
	local want=$1 desc="$2"
	shift 2
	next_test
	submit "$@"
	if [ $RC -ne 0 ]; then
		fail "[$TEST_NO] $desc (expected accept with $want nodes, sbatch exit code $RC)"
		return
	fi
	local nodes
	nodes=$(scontrol show job "$JOBID" | grep -oP 'NumNodes=\K[^ ]+' | head -1)
	# A pending job shows the node count as a range "min-max", such as NumNodes=2-2
	if [ "$nodes" = "$want" ] || [ "$nodes" = "$want-$want" ]; then
		pass "[$TEST_NO] $desc"
	else
		fail "[$TEST_NO] $desc (expected NumNodes=$want, got NumNodes=$nodes)"
	fi
}

# Usage: expect_modify accept|reject "description" scontrol-update-arguments...
# Submits a held job with the sbatch options in the array MODIFY_JOB (default: a job in P_CPU)
# and modifies it with "scontrol update job=JOBID ..."
expect_modify() {
	local want=$1 desc="$2"
	shift 2
	next_test
	if [ ${#MODIFY_JOB[@]} -eq 0 ]; then
		MODIFY_JOB=(-p "$P_CPU" -n 1 -t 60)
	fi
	submit "${MODIFY_JOB[@]}"
	if [ $RC -ne 0 ]; then
		fail "[$TEST_NO] $desc (could not submit the job to be modified)"
		return
	fi
	scontrol update job="$JOBID" "$@" 2>>"$STDERR"
	RC=$?
	if { [ "$want" = accept ] && [ $RC -eq 0 ]; } || { [ "$want" = reject ] && [ $RC -ne 0 ]; }; then
		pass "[$TEST_NO] $desc"
	else
		fail "[$TEST_NO] $desc (expected $want, scontrol exit code $RC)"
	fi
}

section() {
	echo
	echo "=== $1 ==="
}

#
# 0. Compare the partitions in slurmctld with the partitions table in job_submit.lua
#
section "0. Partitions in slurmctld compared to $LUA_FILE (account ${ACCOUNT:-default})"
printf "%-20s %-6s %-10s %8s %6s %5s  %s\n" Partition State Pattern numcores entire gpus Usable
for p in "${ALL_PARTITIONS[@]}"; do
	if line=$(pattern_of "$p"); then
		read -r pat cores ent gpus <<< "$line"
	else
		pat="UNLISTED" cores="-" ent="-" gpus="-"
	fi
	usable "$p" "$ACCOUNT" && use=yes || use=no
	printf "%-20s %-6s %-10s %8s %6s %5s  %s\n" "$p" "${STATE[$p]}" "$pat" "$cores" "$ent" "$gpus" "$use"
done
echo
for p in "${ALL_PARTITIONS[@]}"; do
	: > "$STDERR"
	if ! line=$(pattern_of "$p"); then
		fail "Partition $p is not listed in job_submit.lua, so all jobs to it are rejected"
		continue
	fi
	read -r pat cores ent gpus <<< "$line"
	# CPUs and GPUs per node as reported by sinfo (for example "24" and "gpu:A100:4(S:0-1)")
	node_cpus=$(sinfo -h -p "$p" -o %c | sort -u | tr '\n' ' ' | sed 's/ $//')
	node_gpus=$(sinfo -h -p "$p" -o %G | sed -En 's/.*gpu(:[^:,(]+)?:([0-9]+).*/\2/p' | sort -u | tr '\n' ' ' | sed 's/ $//')
	if [ "$node_cpus" = "$cores" ]; then
		pass "Partition $p: numcores=$cores matches the nodes"
	else
		echo "sinfo reports CPUs per node: $node_cpus" > "$STDERR"
		fail "Partition $p: numcores=$cores in pattern $pat does not match the nodes"
	fi
	# job_submit.lua only uses num_gpus to tell GPU partitions (num_gpus > 0) from CPU partitions,
	# so a different number of GPUs (for example a node with a failed GPU) is only a warning
	if [ "${node_gpus:-0}" = "$gpus" ]; then
		pass "Partition $p: num_gpus=$gpus matches the nodes"
	elif [ "$gpus" -gt 0 ] && [ -n "$node_gpus" ] && [[ " $node_gpus " != *" 0 "* ]]; then
		echo "sinfo reports GPUs per node: $node_gpus" > "$STDERR"
		sinfo -h -p "$p" -o '%N %G' | sed 's/^/sinfo: /' >> "$STDERR"
		warn "Partition $p: num_gpus=$gpus in pattern $pat differs from the nodes (a GPU partition in both cases)"
	else
		echo "sinfo reports GPUs per node: ${node_gpus:-0}" > "$STDERR"
		fail "Partition $p: num_gpus=$gpus in pattern $pat does not match the nodes"
	fi
done

echo
echo "Selected partitions for the tests:"
echo "  P_CPU=$P_CPU ($C_CPU cores)  P_WHOLE=$P_WHOLE ($C_WHOLE cores)  P_BIG=$P_BIG  P_BIGMEM=$P_BIGMEM ($C_BIGMEM cores)"
echo "  P_GPU=$P_GPU  P_GPU2=$P_GPU2  GPU_TYPE=$GPU_TYPE"
echo "  P_SMALLMEM=$P_SMALLMEM  P_SMALLMEM_BIG=$P_SMALLMEM_BIG  MAX_MEM_PER_GPU=${MAX_MEM_PER_GPU:-(not found)} MB"
echo "Script argument limits in job_submit.lua: maxargc=${MAXARGC:-(not found)} maxarglen=${MAXARGLEN:-(not found)}"
if [ -z "$P_GPU" ]; then
	echo "  NOTE: No GPU partition is usable by account ${ACCOUNT:-default}, set ACCOUNT=... to test GPU partitions"
fi

if [ $LIST_ONLY -eq 1 ]; then
	echo
	echo "Summary: $NPASS passed, $NFAIL failed, $NWARN warnings"
	[ $NFAIL -eq 0 ]
	exit
fi
if [ -z "$P_CPU" ]; then
	echo "ERROR: No usable partial-node CPU partition was found for the tests" >&2
	exit 1
fi

# Remember the size of slurmctld.log (if we can read it) so that we can find the log lines of this test run
LOGFILE=$(scontrol show config | grep -oP '^SlurmctldLogFile\s*=\s*\K\S+')
LOG_OFFSET=""
if [ -n "$LOGFILE" ] && [ -r "$LOGFILE" ]; then
	LOG_OFFSET=$(stat -c %s "$LOGFILE")
fi

section "Does the plugin run for sbatch --test-only?"
sbatch --test-only ${ACCOUNT:+--account="$ACCOUNT"} -p "$P_CPU" -n 1 --mem=0 "$SCRIPT" >"$STDERR" 2>&1
if grep -q "not allowed" "$STDERR"; then
	echo "INFO: Yes, job_submit.lua is called for --test-only"
else
	echo "INFO: No, job_submit.lua is NOT called for --test-only (use --hold for testing)"
fi

section "1. Partitions"
expect reject "No partition specified"
expect reject "Invalid partition" -p nonexistent_partition -n 1
if have "Second partition requires entire nodes" P_WHOLE; then
	expect reject "Second partition requires entire nodes ($P_CPU,$P_WHOLE)" -p "$P_CPU,$P_WHOLE" -n "$C_CPU"
fi
if have "Partitions need different node counts" P_BIG; then
	expect reject "Partitions need different node counts ($P_CPU,$P_BIG)" -p "$P_CPU,$P_BIG" -n $((C_CPU + 1))
fi

section "2. Automatic number of nodes"
expect_nodes 1 "1 node for -n 4" -p "$P_CPU" -n 4
expect_nodes 2 "2 nodes for -n $((2 * C_CPU))" -p "$P_CPU" -n $((2 * C_CPU))
expect_nodes 2 "2 nodes for -n $((C_CPU / 2)) -c 4" -p "$P_CPU" -n $((C_CPU / 2)) -c 4
if have "2 nodes in an entire-node partition" P_WHOLE; then
	expect_nodes 2 "2 nodes for -n $((2 * C_WHOLE)) in $P_WHOLE" -p "$P_WHOLE" -n $((2 * C_WHOLE))
fi
expect_nodes 1 "1 node for --ntasks-per-node=$C_CPU" -p "$P_CPU" --ntasks-per-node="$C_CPU"
expect_nodes 1 "Explicit -N 1 is kept" -p "$P_CPU" -N 1 -n 4
expect reject "-n $((C_CPU + 6)) gives 2 partial nodes" -p "$P_CPU" -n $((C_CPU + 6))
expect_nodes 2 "Job array gets 2 nodes per task" -p "$P_CPU" -n $((2 * C_CPU)) -a 1-3

section "3. Entire nodes"
if have "Entire-node partition tests" P_WHOLE; then
	expect reject "Partial node in $P_WHOLE" -p "$P_WHOLE" -n 4
	expect accept "Entire node in $P_WHOLE" -p "$P_WHOLE" -n "$C_WHOLE"
	if [ $((C_WHOLE % 4)) -eq 0 ]; then
		expect accept "Entire node in $P_WHOLE with -c 4" -p "$P_WHOLE" -n $((C_WHOLE / 4)) -c 4
	fi
fi
expect reject "Multi-node job with partial nodes" -p "$P_CPU" -N 2 -n "$C_CPU"
expect accept "Node range -N 2-4 with entire max nodes" -p "$P_CPU" -N 2-4 -n $((4 * C_CPU))
expect reject "Node range -N 2-4 with entire min nodes (policy uses max nodes)" -p "$P_CPU" -N 2-4 -n $((2 * C_CPU))

section "4. GPUs"
expect reject "--gres=gpu:1 in CPU partition $P_CPU" -p "$P_CPU" -n 1 --gres=gpu:1
expect reject "--gpus=1 in CPU partition $P_CPU" -p "$P_CPU" -n 1 --gpus=1
expect accept "-c 4 in CPU partition (tres_per_task without GPUs)" -p "$P_CPU" -n 1 -c 4
if have "GPU partition tests" P_GPU; then
	expect reject "GPU partition $P_GPU without GPUs" -p "$P_GPU" -n 1
	expect accept "--gres=gpu:1" -p "$P_GPU" -n 1 --gres=gpu:1
	expect accept "--gpus=1" -p "$P_GPU" -n 1 --gpus=1
	expect accept "--gpus-per-task=1" -p "$P_GPU" -n 2 --gpus-per-task=1
	if [ "${G_GPU:-0}" -ge 2 ]; then
		expect accept "--gpus-per-node=2" -p "$P_GPU" -n 1 --gpus-per-node=2
	fi
	expect reject "--gres=gpu:0" -p "$P_GPU" -n 1 --gres=gpu:0
	if [ -n "$GPU_TYPE" ]; then
		expect accept "--gres=gpu:$GPU_TYPE:1" -p "$P_GPU" -n 1 --gres=gpu:"$GPU_TYPE":1
	fi
	expect reject "--gpus=1 in GPU and CPU partitions" -p "$P_GPU,$P_CPU" -n 1 --gpus=1
	# Memory requests are permitted in GPU partitions (but see the special case P_SMALLMEM below)
	expect accept "--mem=10G in GPU partition $P_GPU" -p "$P_GPU" -n 1 --gpus=1 --mem=10G
	expect accept "--mem-per-cpu=4G in GPU partition $P_GPU" -p "$P_GPU" -n 1 --gpus=1 --mem-per-cpu=4G
	expect accept "--mem-per-gpu=10G in GPU partition $P_GPU" -p "$P_GPU" -n 1 --gpus=1 --mem-per-gpu=10G
	expect accept "No --mem in GPU partition $P_GPU (memory from CPUs and GPUs)" -p "$P_GPU" -n 8 --gpus=1
	expect accept "--mem=10G in CPU partition $P_CPU" -p "$P_CPU" -n 1 --mem=10G
	expect accept "--mem-per-cpu=4G in CPU partition $P_CPU" -p "$P_CPU" -n 1 --mem-per-cpu=4G
fi
if have "--mem in the second GPU partition" P_GPU P_GPU2; then
	expect accept "--mem=10G in GPU partitions $P_GPU,$P_GPU2" -p "$P_GPU,$P_GPU2" -n 1 --gpus=1 --mem=10G
fi
# Special case: some nodes in P_SMALLMEM have only 192 GB of RAM, so --mem must not exceed
# MAX_MEM_PER_GPU times the number of GPUs (--mem is per node, the GPUs are counted for all nodes)
if have "--mem per GPU in the partition with 192 GB nodes" P_SMALLMEM; then
	M=$MAX_MEM_PER_GPU
	expect accept "--mem=${M}M with 1 GPU in $P_SMALLMEM (the limit)" -p "$P_SMALLMEM" -n 1 --gpus=1 --mem=${M}M
	expect reject "--mem=$((M + 1024))M with 1 GPU in $P_SMALLMEM" -p "$P_SMALLMEM" -n 1 --gpus=1 --mem=$((M + 1024))M
	expect accept "--mem=$((2 * M))M with --gres=gpu:2 in $P_SMALLMEM" \
		-p "$P_SMALLMEM" -n 1 --gres=gpu:2 --mem=$((2 * M))M
	expect reject "--mem=$((2 * M + 1024))M with --gres=gpu:2 in $P_SMALLMEM" \
		-p "$P_SMALLMEM" -n 1 --gres=gpu:2 --mem=$((2 * M + 1024))M
	expect accept "--mem=$((2 * M))M with -n 2 --gpus-per-task=1 in $P_SMALLMEM" \
		-p "$P_SMALLMEM" -n 2 --gpus-per-task=1 --mem=$((2 * M))M
	expect reject "--mem=$((2 * M + 1024))M with -n 2 --gpus-per-task=1 in $P_SMALLMEM" \
		-p "$P_SMALLMEM" -n 2 --gpus-per-task=1 --mem=$((2 * M + 1024))M
	expect accept "--mem=${M}M per node with -N 2 --gpus-per-node=1 in $P_SMALLMEM" \
		-p "$P_SMALLMEM" -N 2 -n 2 --gpus-per-node=1 --mem=${M}M
	expect reject "--mem=${M}M per node with -N 2 --gpus=1 in $P_SMALLMEM" \
		-p "$P_SMALLMEM" -N 2 -n 2 --gpus=1 --mem=${M}M
	expect accept "No --mem with 1 GPU in $P_SMALLMEM" -p "$P_SMALLMEM" -n 1 --gpus=1
	if have "--mem per GPU in the partition with 768 GB nodes" P_SMALLMEM_BIG; then
		expect accept "--mem=$((M + 1024))M with 1 GPU in $P_SMALLMEM_BIG" \
			-p "$P_SMALLMEM_BIG" -n 1 --gpus=1 --mem=$((M + 1024))M
		expect reject "--mem=$((M + 1024))M with 1 GPU in $P_SMALLMEM_BIG,$P_SMALLMEM" \
			-p "$P_SMALLMEM_BIG,$P_SMALLMEM" -n 1 --gpus=1 --mem=$((M + 1024))M
	fi
fi
if have "Two GPU partitions" P_GPU P_GPU2; then
	expect accept "--gpus=1 in two GPU partitions" -p "$P_GPU,$P_GPU2" -n 1 --gpus=1
fi

section "5. Memory"
expect reject "--mem=0" -p "$P_CPU" -n 1 --mem=0
expect reject "--mem-per-cpu=0" -p "$P_CPU" -n 1 --mem-per-cpu=0
if have "--mem-per-gpu tests" P_GPU; then
	expect reject "--mem-per-gpu=0" -p "$P_GPU" -n 1 --gpus=1 --mem-per-gpu=0
fi
if have "Big-memory partition tests" P_BIGMEM; then
	expect reject "Big-memory partition $P_BIGMEM without --mem" -p "$P_BIGMEM" -n 1
	expect accept "Big-memory partition with --mem=$BIGMEM_MIN_MEM" -p "$P_BIGMEM" -n "$C_BIGMEM" --mem="$BIGMEM_MIN_MEM"
	expect reject "Big-memory partition with --mem=100G" -p "$P_BIGMEM" -n "$C_BIGMEM" --mem=100G
fi

section "6. Job name and script arguments"
expect reject "Reserved job name MAINT" -p "$P_CPU" -n 1 -J MAINT
# check_arg_list() in job_submit.lua: argc counts the job script as well as its arguments,
# so maxargc arguments means argc <= maxargc+1.  The argument length is the sum of (length + 1) of
# each argument, which must be <= maxarglen, so a single argument may have maxarglen-1 characters.
if [ -n "$MAXARGC" ]; then
	mapfile -t ARGS < <(seq 1 "$MAXARGC")
	expect accept "$MAXARGC script arguments (argc=$((MAXARGC + 1)))" -p "$P_CPU" -n 1 -- "${ARGS[@]}"
	ARGS+=("$((MAXARGC + 1))")
	expect reject "$((MAXARGC + 1)) script arguments (argc=$((MAXARGC + 2)))" -p "$P_CPU" -n 1 -- "${ARGS[@]}"
else
	skip "Number of script arguments (maxargc not found in $LUA_FILE)"
fi
# Linux limits a single command line argument to 128 kB (MAX_ARG_STRLEN)
if [ -n "$MAXARGLEN" ] && [ "$MAXARGLEN" -le 131072 ]; then
	# A string of N characters "x"
	xstring() { printf "%$1s" "" | tr ' ' x; }
	expect accept "Script argument of $((MAXARGLEN - 1)) characters (length=$MAXARGLEN)" \
		-p "$P_CPU" -n 1 -- "$(xstring $((MAXARGLEN - 1)))"
	expect reject "Script argument of $MAXARGLEN characters (length=$((MAXARGLEN + 1)))" \
		-p "$P_CPU" -n 1 -- "$(xstring "$MAXARGLEN")"
elif [ -n "$MAXARGLEN" ]; then
	skip "Length of script arguments (maxarglen=$MAXARGLEN exceeds the Linux limit of a single argument)"
else
	skip "Length of script arguments (maxarglen not found in $LUA_FILE)"
fi

section "7. Job modification"
if have "Change partition" P_WHOLE; then
	expect_modify reject "Change partition" partition="$P_WHOLE"
fi
expect_modify reject "Change number of nodes" numnodes=2
expect_modify reject "Change job name to MAINT" name=MAINT
expect_modify accept "Reduce time limit" timelimit=10
if have "Change memory per node in a GPU partition" P_GPU; then
	MODIFY_JOB=(-p "$P_GPU" -n 1 --gpus=1 -t 60)
	expect_modify reject "Change memory per node in GPU partition $P_GPU" MinMemoryNode=10G
	expect_modify reject "Change memory per CPU in GPU partition $P_GPU" MinMemoryCPU=4G
	MODIFY_JOB=()
fi

if [ $INTERACTIVE -eq 1 ]; then
	section "8. Interactive jobs (time limit $INTERACTIVE_MAX_TIME minutes)"
	# The plugin prints "Job time limit is set to N minutes" when it reduces the time limit
	salloc --no-shell --immediate=10 --job-name="${JOB_NAME}_interactive" ${ACCOUNT:+--account="$ACCOUNT"} \
		-p "$P_CPU" -n 1 -t 600 >"$STDERR" 2>&1
	if grep -q "time limit is set to $INTERACTIVE_MAX_TIME minutes" "$STDERR"; then
		pass "salloc -t 600 is limited to $INTERACTIVE_MAX_TIME minutes"
	else
		fail "salloc -t 600 is limited to $INTERACTIVE_MAX_TIME minutes"
	fi
	scancel --user="$USER" --name="${JOB_NAME}_interactive" 2>/dev/null
	if have "srun in GPU partition" P_GPU; then
		srun --immediate=10 --job-name="${JOB_NAME}_interactive" ${ACCOUNT:+--account="$ACCOUNT"} \
			-p "$P_GPU" -n 1 --gpus=1 -t 600 hostname >"$STDERR" 2>&1
		if grep -q "time limit is set to $INTERACTIVE_MAX_TIME minutes" "$STDERR"; then
			pass "srun -t 600 is limited to $INTERACTIVE_MAX_TIME minutes"
		else
			fail "srun -t 600 is limited to $INTERACTIVE_MAX_TIME minutes"
		fi
	fi
fi

# Show the slurmctld.log lines of the rejected jobs.  Every job rejected by job_submit.lua logs a "BAD:" line
# with job_name=${JOB_NAME}_N, where N is the test number.  If there is no such line, the job was rejected
# by Slurm itself before or after job_submit.lua (or with a job name given by the test, such as MAINT).
if [ ${#REJECTED[@]} -gt 0 ]; then
	section "slurmctld.log lines of the rejected jobs (these BAD: lines are expected)"
	if [ -n "$LOG_OFFSET" ]; then
		# Our own BAD: lines written since this test run started
		tail -c +$((LOG_OFFSET + 1)) "$LOGFILE" | grep "user $USER(.* BAD:" > "$STDERR"
		for test in "${REJECTED[@]}"; do
			IFS='|' read -r n name desc <<< "$test"
			echo "[$n] $desc"
			# Some log lines have text between the job name and BAD:, such as "job_name=X for 2 nodes ... BAD:"
			if grep -q "job_name=$name .*BAD:" "$STDERR"; then
				grep "job_name=$name .*BAD:" "$STDERR" | sed "s/.*job_name=$name /      | /"
			else
				echo "      | (no BAD: line with job_name=$name: the job was rejected by Slurm itself)"
			fi
		done
	else
		echo "Cannot read the slurmctld log file ${LOGFILE:-(unknown)}, on the slurmctld server you may run:"
		echo "  grep -E 'job_name=(${JOB_NAME}_[0-9]+|MAINT) .*BAD:' $LOGFILE"
		echo "The number N in job_name=${JOB_NAME}_N is the test number [N] above."
		echo "These BAD: lines are expected for the tests where a job was rejected:"
		for test in "${REJECTED[@]}"; do
			IFS='|' read -r n name desc <<< "$test"
			echo "  [$n] job_name=$name: $desc"
		done
	fi
fi

echo
echo "Summary: $NPASS passed, $NFAIL failed, $NSKIP skipped, $NWARN warnings"
[ $NFAIL -eq 0 ]
