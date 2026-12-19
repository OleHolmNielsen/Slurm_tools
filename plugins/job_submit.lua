--[[
Niflheim job_submit.lua file for Slurm based upon the source file etc/job_submit.lua.example

For more information check https://slurm.schedmd.com/job_submit_plugins.html
An example is in the source code at .../etc/job_submit.lua.example
See also the Wiki page https://wiki.fysik.dtu.dk/Niflheim_system/Slurm_configuration/#job-submit-plugins

NOTES:
* The slurm.log_info() function logs to the slurmctld.log
    We print the "badstring" string to identify bad job submissions.
* The slurm.log_user() function prints an error message to the user's terminal.
* Slurm Error numbers are defined in the source file slurm/slurm_errno.h
* For the list of available Lua slurm.* fields check the job_desc variable
    in src/plugins/job_submit/lua/job_submit_lua.c
* The job_submit.lua file is called with these arguments:
    job_desc (input/output) the job allocation request specifications.
    job_ptr (input/output) slurmctld daemon's current data structure for the job to be modified.
    part_list (input) List of pointer to partitions which this user is authorized to use.
    modify_uid (input) user ID initiating the request.
    See https://slurm.schedmd.com/job_submit_plugins.html#lua
* This script is written for Lua 5.3.4 (as used by slurmctld) and also works with Lua 5.4.
    Note that Lua 5.3 string.format("%d" or "%u") requires numbers with an integer value.

ERROR NUMBERS:
Error numbers are defined in the source file /usr/include/slurm/slurm_errno.h
Prior to Slurm 23.02 we have to define error symbols manually, see https://support.schedmd.com/show_bug.cgi?id=14500
Only a few selected symbols ESLURM_* were exposed to the Lua script, but from Slurm 23.02 all the error codes are exposed.
--]]

local badstring="BAD:"	-- This string is printed to slurmctld.log and can be grepped for
local userinfo=""		-- Set by get_userinfo() for each job
--[[
-- Prior to Slurm 23.02 we had to define these error codes:
slurm.ESLURM_INVALID_PARTITION_NAME=2000
slurm.ESLURM_INVALID_NODE_COUNT=2006
slurm.ESLURM_PATHNAME_TOO_LONG=2012
slurm.ESLURM_BAD_TASK_COUNT=2025
slurm.ESLURM_INVALID_TASK_MEMORY=2044
slurm.ESLURM_INVALID_GRES=2072
--]]

--
-- Define our website baseurl where user information pages are listed
--
local baseurl="https://wiki.fysik.dtu.dk/Niflheim_users/Niflheim_Getting_Started/"

--
-- Define our partitions and defaults
--
local partitions = {
	-- partition name (NOTE: a substring which begins the name), number of cores, entire node is 0/1, number of gpus
	-- Multiple partitions can be lumped together, for example, xeon24, xeon24_512, xeon24_1024 as "xeon24"
	{ partition="xeon24", numcores=24, entirenode=0, num_gpus=0 },
	{ partition="xeon32", numcores=32, entirenode=0, num_gpus=0 },
	{ partition="xeon40", numcores=40, entirenode=1, num_gpus=0 },
	{ partition="xeon56", numcores=56, entirenode=1, num_gpus=0 },
	{ partition="sm3090", numcores=80, entirenode=0, num_gpus=10 },
	{ partition="epyc96", numcores=96, entirenode=1, num_gpus=0 },
	{ partition="a100", numcores=128, entirenode=0, num_gpus=4 },
	{ partition="h200", numcores=96, entirenode=0, num_gpus=4 }
}
-- We do not define the default_partition, so jobs MUST specify partition
local default_partition=nil	-- If set (e.g. "xeon24"), this partition is used when none was requested
local default_nodes=1			-- Number of nodes if none was requested
local default_tasks=1			-- Number of tasks if none was requested
local interactive_max_time=240	-- Default maximum time in minutes for all interactive jobs

-- Special case: Some nodes in the partition small_mem_partition have only 192 GB of RAM,
-- so jobs requesting more than max_mem_per_gpu memory (MB) per GPU with --mem
-- must be submitted to the partition big_mem_partition (nodes with 768 GB RAM) instead.
local small_mem_partition="sm3090el9"
local big_mem_partition="sm3090el9_768"
local max_mem_per_gpu=40*1024	-- 40 GB in MB (formatted with %.0f/%g, so any value is safe with Lua 5.3)

--
-- Define functions to be used
--

-- Return the entry in the "partitions" table whose name begins the partition name pname,
-- or nil if the partition is not listed.
local function find_partition (pname)
	for i, p in ipairs(partitions) do
		if string.find(pname, p.partition, 1, true) == 1 then
			return p
		end
	end
	return nil
end

-- Check for interactive jobs
local function check_interactive_job (job_desc, part_list, submit_uid, log_prefix)
	if job_desc.script == nil or job_desc.script == "" then
		-- Job script is missing, so we assume that this is an interactive job
		slurm.log_info("%s: user %s submitted an interactive job to partition(s) %s",
			log_prefix, userinfo, job_desc.partition)
		slurm.log_user("NOTICE: Job script is missing, assuming an interactive job")
		local max_time = interactive_max_time
		if job_desc.partition == nil or job_desc.partition == "" then	-- Just a sanity check of partition
			job_desc.time_limit = max_time	-- Set a new job max_time
			slurm.log_user("Interactive job time limit is set to %d minutes", max_time)
			return slurm.SUCCESS
		end
		-- Loop over the (possibly multiple) partitions requested by the job
		--   Split job_desc.partition on the "," separator between multiple PartitionNames (such as a,b,c)
		--   See gmatch examples at http://lua-users.org/wiki/StringLibraryTutorial
		for pjob in string.gmatch(job_desc.partition, "[^,]+") do	-- Select substrings without comma ("^," means not-comma)
			-- Loop over partitions in part_list to determine the partition's max_time time limit
			for i, p in pairs(part_list) do
				if pjob == p.name then
					if p.max_time ~= nil and p.max_time < max_time then
						max_time = p.max_time		-- Reduce job max_time to the partition p.max_time
					end
					break	-- no more partitions to check
				end
			end
			if job_desc.time_limit == nil or job_desc.time_limit > max_time then
				job_desc.time_limit = max_time	-- Set a new job max_time
				slurm.log_info("%s: NOTICE: Job time_limit in partition %s has been set to %d minutes",
					log_prefix, pjob, max_time)
				slurm.log_user("        Job time limit is set to %d minutes on partition %s",
					max_time, pjob)
			end
		end
	end
	return slurm.SUCCESS
end

-- Check for unspecified partition
-- Policy: the partition MUST be specified by the job
local partitions_page="Our partitions are listed in " .. baseurl .. "#compute-node-partitions"
local script_error="ERROR: Please modify your batch job script"
local function check_partition_unspecified (job_desc, part_list, submit_uid, log_prefix)
	-- Informational web pages
	local sbatch_msg="Please read the sbatch manual page about setting partitions with -p/--partition"
	local support_msg="NOTICE: Please contact your local support people if you do not know how to use partitions"
	-- The case where the job does not specify the partition name
	if job_desc.partition == nil then
		slurm.log_info("%s: user %s %s no partition specified", log_prefix, userinfo, badstring)
		slurm.log_user("WARNING: The compute node partition has not been specified!")
		slurm.log_user(sbatch_msg)
		slurm.log_user(partitions_page)
		slurm.log_user(script_error)
		slurm.log_user(support_msg)
		-- Setting partition to the default partition (if defined)
		if default_partition ~= nil then
			job_desc.partition = default_partition
			slurm.log_user("Setting default partition: %s", job_desc.partition)
			return slurm.SUCCESS
		else
			-- Reject jobs that did not specify any partitions
			return slurm.ESLURM_INVALID_PARTITION_NAME
		end
	end
	return slurm.SUCCESS
end

-- Sanity check of partition
-- The above check_partition_unspecified should be called first
local function check_partition_name (job_desc, part_list, submit_uid, log_prefix)
	-- Check if each requested partition name is valid (maybe sbatch already checked this)
	-- Multiple partitions may be requested as a comma separated list (such as a,b,c)
	for pjob in string.gmatch(job_desc.partition, "[^,]+") do
		if find_partition(pjob) == nil then
			slurm.log_info("%s: user %s %s Invalid partition %s specified",
				log_prefix, userinfo, badstring, pjob)
			slurm.log_user("ERROR: You have specified an invalid or unknown partition %s!", pjob)
			slurm.log_user(partitions_page)
			slurm.log_user(script_error)
			return slurm.ESLURM_INVALID_PARTITION_NAME
		end
	end
	return slurm.SUCCESS
end

-- Sanity check of partition modification
local function modify_partition (job_desc, job_ptr, part_list, modify_uid, log_prefix)
	if job_desc.partition == nil or job_desc.partition == job_ptr.partition then
		-- The case where the modify request does not modify the partition name
		return slurm.SUCCESS
	else
		slurm.log_user("Change of partition not permitted: %s", job_desc.partition)
		return slurm.ESLURM_INVALID_PARTITION_NAME
	end
end

-- Sanity check of argument list in sbatch command:
--    sbatch [OPTIONS(0)...] [ : [OPTIONS(N)...]] script(0) [args(0)...]
-- Do not allow too long argument strings:
-- Very long strings might potentially cause Slurm to crash due to a database issue!
local function check_arg_list (job_desc, part_list, submit_uid, log_prefix)
	local maxargc=10	-- Maximum number of job script arguments
	local maxarglen=1024	-- Maximum length of job script arguments, should be less than 1000000
	if job_desc.argc == 1 then
		return slurm.SUCCESS
	elseif job_desc.argc > (maxargc+1) then
		slurm.log_info("%s: user %s %s argc=%u is too large",
			log_prefix, userinfo, badstring, job_desc.argc)
		slurm.log_user("ERROR: The number of script arguments %u is too large, maximum is %u",
			job_desc.argc - 1, maxargc)
		slurm.log_user(script_error)
		return slurm.ESLURM_PATHNAME_TOO_LONG
	else
		-- Calculate total length of argument strings
		local arglength=0
		for i = 1, job_desc.argc - 1 do
			if job_desc.argv[i] ~= nil then
				arglength = arglength + string.len(job_desc.argv[i]) + 1
			end
		end
		if arglength > maxarglen then
			slurm.log_info("%s: user %s %s argc=%u argv list length=%u",
				log_prefix, userinfo, badstring, job_desc.argc, arglength)
			slurm.log_user("ERROR: The script argument list exceeds %u characters, length=%u",
				maxarglen, arglength)
			slurm.log_user(script_error)
			return slurm.ESLURM_PATHNAME_TOO_LONG
		end
		return slurm.SUCCESS
	end
end

-- Sanity check of number of nodes (default=slurm.NO_VAL)
-- Policy: If the job did not specify the number of nodes, we calculate the number of nodes
-- needed for the job's CPUs (num_tasks * cpus_per_task) from the cores per node in the partition.
-- If the number of tasks is unknown, default_nodes is used.
local function check_num_nodes (job_desc, part_list, submit_uid, log_prefix)
	if job_desc.min_nodes ~= slurm.NO_VAL or job_desc.max_nodes ~= slurm.NO_VAL then
		return slurm.SUCCESS	-- The number of nodes was specified by the job
	end
	local sbatch_msg="Please read the sbatch manual page about setting nodes with -N/--nodes"
	slurm.log_user("NOTICE: The number of nodes has not been specified.")
	slurm.log_user(sbatch_msg)
	local num_nodes = default_nodes
	if job_desc.num_tasks ~= slurm.NO_VAL then
		local cpus_per_task = 1		-- Default value
		if job_desc.cpus_per_task ~= slurm.NO_VAL16 then
			cpus_per_task = job_desc.cpus_per_task
		end
		local num_cpus = job_desc.num_tasks * cpus_per_task
		-- Calculate the number of nodes in each of the (possibly multiple) requested partitions
		local nodes_needed = nil
		for pjob in string.gmatch(job_desc.partition, "[^,]+") do
			local p = find_partition(pjob)
			if p ~= nil then
				local nodes = math.ceil(num_cpus / p.numcores)
				if nodes_needed == nil then
					nodes_needed = nodes
				elseif nodes ~= nodes_needed then
					-- The partitions have different numbers of cores per node, so we cannot choose
					slurm.log_info("%s: user %s %s No nodes specified for %u CPUs in partitions %s",
						log_prefix, userinfo, badstring, num_cpus, job_desc.partition)
					slurm.log_user("ERROR: The partitions %s need different numbers of nodes for %u CPUs.",
						job_desc.partition, num_cpus)
					slurm.log_user("Please specify the number of nodes with -N/--nodes")
					slurm.log_user(script_error)
					return slurm.ESLURM_INVALID_NODE_COUNT
				end
			end
		end
		if nodes_needed ~= nil then
			num_nodes = nodes_needed
		end
	end
	if num_nodes == nil then
		slurm.log_info("%s: user %s %s No max_nodes specified, min=0x%x max=0x%x ntasks=0x%x",
			log_prefix, userinfo, badstring, job_desc.min_nodes, job_desc.max_nodes, job_desc.num_tasks)
		slurm.log_user(script_error)
		return slurm.ESLURM_INVALID_NODE_COUNT
	end
	job_desc.min_nodes = num_nodes
	job_desc.max_nodes = num_nodes
	slurm.log_user("NOTICE: Setting the number of nodes to %u", num_nodes)
	return slurm.SUCCESS
end

-- Return the memory option requested by the job, such as "--mem=80000" (MB),
-- or nil if the job does not request memory (the partition's default memory is then used).
-- Note: --mem-per-gpu=N is stored in job_desc.mem_per_tres as a string such as "gres/gpu:N"
local function memory_request (job_desc)
	if job_desc.min_mem_per_node ~= nil then
		return string.format("--mem=%.0f", job_desc.min_mem_per_node)
	elseif job_desc.min_mem_per_cpu ~= nil then
		return string.format("--mem-per-cpu=%.0f", job_desc.min_mem_per_cpu)
	elseif job_desc.mem_per_tres ~= nil and string.find(job_desc.mem_per_tres, "gpu", 1, true) then
		return "--mem-per-gpu (" .. job_desc.mem_per_tres .. ")"
	end
	return nil
end

-- Sanity check of modified memory in GPU partitions (see check_gpus)
local function modify_gpu_memory (job_desc, job_ptr, part_list, modify_uid, log_prefix)
	if memory_request(job_desc) == nil or job_ptr.partition == nil then
		return slurm.SUCCESS	-- The modify request does not change the memory
	end
	for pjob in string.gmatch(job_ptr.partition, "[^,]+") do
		local p = find_partition(pjob)
		if p ~= nil and p.num_gpus > 0 then
			slurm.log_user("Change of memory is not permitted in the GPU partition %s", pjob)
			return slurm.ESLURM_INVALID_TASK_MEMORY
		end
	end
	return slurm.SUCCESS
end

-- Sanity check of modified number of nodes (default=slurm.NO_VAL)
local function modify_num_nodes (job_desc, job_ptr, part_list, modify_uid, log_prefix)
	if job_desc.min_nodes == slurm.NO_VAL and job_desc.max_nodes == slurm.NO_VAL then
		-- The case where the modify request does not modify the min_nodes or max_nodes
		return slurm.SUCCESS
	else
		slurm.log_user("Change of number of nodes not permitted")
		return slurm.ESLURM_INVALID_NODE_COUNT
	end
end

-- Sanity check of number of tasks (default num_tasks=slurm.NO_VAL)
local function check_num_tasks (job_desc, part_list, submit_uid, log_prefix)
	-- NOTE: From Slurm 23.02 job_desc.num_tasks may be undefined, see https://support.schedmd.com/show_bug.cgi?id=17564
	-- In https://support.schedmd.com/show_bug.cgi?id=17564#c6 --ntasks-per-gpu currently causes num_tasks to be set (might change in the future)
	local sbatch_msg="Please read the sbatch manual page about setting tasks with -n/--tasks or --ntasks-per-node or --ntasks-per-gpu"
	if job_desc.num_tasks == slurm.NO_VAL then
		-- Workaround for Slurm 23.02 where job_desc.num_tasks is undefined at job submission time
		if job_desc.ntasks_per_node ~= slurm.NO_VAL16 and job_desc.min_nodes ~= slurm.NO_VAL then
			job_desc.num_tasks = job_desc.ntasks_per_node * job_desc.min_nodes
			slurm.log_user("Setting number of tasks: %u", job_desc.num_tasks)
			return slurm.SUCCESS
		end
		slurm.log_info("%s: user %s %s No num_tasks specified",
			log_prefix, userinfo, badstring)
		slurm.log_user("WARNING: The number of tasks has not been specified!")
		slurm.log_user(sbatch_msg)
		if job_desc.min_nodes ~= slurm.NO_VAL then
			-- Setting 1 task per node
			job_desc.num_tasks = job_desc.min_nodes
			slurm.log_user("Setting default number of tasks to the number of nodes: %u", job_desc.num_tasks)
			return slurm.SUCCESS
		elseif default_tasks ~= nil then
			-- Setting the default number of tasks
			job_desc.num_tasks = default_tasks
			slurm.log_user("Setting default number of tasks: %u", job_desc.num_tasks)
			return slurm.SUCCESS
		else
			slurm.log_user(script_error)
			return slurm.ESLURM_BAD_TASK_COUNT
		end
	else
		return slurm.SUCCESS
	end
end

-- Sanity check of modified number of tasks (default num_tasks=slurm.NO_VAL)
local function modify_num_tasks (job_desc, job_ptr, part_list, modify_uid, log_prefix)
	-- The cases where the modify request does not modify the num_tasks
	if job_desc.num_tasks == slurm.NO_VAL then
		return slurm.SUCCESS
	elseif job_ptr.num_tasks ~= slurm.NO_VAL then
		if job_desc.num_tasks == job_ptr.num_tasks then
			return slurm.SUCCESS
		end
	end
	slurm.log_user("Change of number of tasks not permitted")
	return slurm.ESLURM_BAD_TASK_COUNT
end


--Forbid the use of jobname="MAINT"
local function forbid_reserved_name (job_desc, part_list, submit_uid, log_prefix)
	local reserved="MAINT"
	if job_desc.name ~= nil and job_desc.name == reserved then
		slurm.log_info("%s: user %s %s JobName=%s reserved",
			log_prefix, userinfo, badstring, reserved)
		slurm.log_user("JobName=%s is reserved. Please use another job name.", reserved)
		slurm.log_user(script_error)
		return slurm.ERROR
	else
		return slurm.SUCCESS
	end
end

-- Check usage of big-memory nodes using --mem=xxx etc.
local function check_big_memory (job_desc, part_list, submit_uid, log_prefix)
	-- Policy: Define acceptable lower limits on memory on a 4 TB node (32 cores)
	local min_mem_per_node = 700000
	local cores_per_node = 32
	local min_mem_per_cpu = min_mem_per_node / cores_per_node
	local usage_page=baseurl .. "#usage-of-big-memory-nodes"
	-- This check only applies to xeon32* partitions (return otherwise)
	if string.find(job_desc.partition, "xeon32", 1, true) == nil then
		return slurm.SUCCESS
	end
	if job_desc.min_mem_per_node == nil and job_desc.min_mem_per_cpu == nil then
		-- Neither min_mem_per_node nor min_mem_per_cpu was specified
		slurm.log_info("%s: user %s %s Job did not specify min_mem_per_* for partition %s",
			log_prefix, userinfo, badstring, job_desc.partition)
		slurm.log_user("Big-memory partition %s requires jobs to specify memory explicitly.", job_desc.partition)
		slurm.log_user("See the Wiki page %s", usage_page)
		return slurm.ESLURM_INVALID_TASK_MEMORY
	end
	-- Note: With Lua 5.1.4 (CentOS 7) printing a nil value generates an error (fixed in 5.3.4),
	-- so we need to check carefully for any nil values (see bug 19564)
	if job_desc.min_mem_per_node ~= nil and job_desc.min_mem_per_node < min_mem_per_node then
		slurm.log_info("%s: user %s %s Memory per node %.0f MB is too small for partition %s",
			log_prefix, userinfo, badstring, job_desc.min_mem_per_node, job_desc.partition)
		slurm.log_user("Big-memory partition %s requires jobs to specify a memory per node of at least %d MB",
			job_desc.partition, min_mem_per_node)
		slurm.log_user("Your job requested %.0f MB", job_desc.min_mem_per_node)
		slurm.log_user("See the Wiki page %s", usage_page)
		return slurm.ESLURM_INVALID_TASK_MEMORY
	end
	if job_desc.min_mem_per_cpu ~= nil and job_desc.min_mem_per_cpu < min_mem_per_cpu then
		slurm.log_info("%s: user %s %s Memory per cpu %.0f MB is too small for partition %s",
			log_prefix, userinfo, badstring, job_desc.min_mem_per_cpu, job_desc.partition)
		slurm.log_user("Big-memory partition %s requires jobs to specify a memory per cpu of at least %d MB",
			job_desc.partition, min_mem_per_cpu)
		slurm.log_user("Your job requested %.0f MB", job_desc.min_mem_per_cpu)
		slurm.log_user("See the Wiki page %s", usage_page)
		return slurm.ESLURM_INVALID_TASK_MEMORY
	end
	return slurm.SUCCESS
end

-- Forbid unlimited memory using --mem=0 etc.
local function forbid_memory_eq_0 (job_desc, part_list, submit_uid, log_prefix)
	local checklist = {
		{ name="--mem",		value=job_desc.min_mem_per_node },
		{ name="--mem-per-cpu",	value=job_desc.min_mem_per_cpu }
	}
	-- There is no job_desc.min_mem_per_gpu field: --mem-per-gpu=N is stored in
	-- job_desc.mem_per_tres as a string such as "gres/gpu:N"
	if job_desc.mem_per_tres ~= nil then
		for item in string.gmatch(job_desc.mem_per_tres, "[^,]+") do
			if string.find(item, "gpu", 1, true) and string.find(item, ":0$") then
				table.insert(checklist, { name="--mem-per-gpu", value=0 })
			end
		end
	end
	for i, check in ipairs(checklist) do
		if check.value ~= nil and check.value == 0 then
			slurm.log_info("%s: user %s %s Memory %s=0 is not allowed",
				log_prefix, userinfo, badstring, check.name)
			slurm.log_user("Specifying ALL memory with %s=0 is not allowed", check.name)
			slurm.log_user(script_error)
			return slurm.ESLURM_INVALID_TASK_MEMORY
		end
	end
	return slurm.SUCCESS
end

-- Check the match of number of CPUs and tasks
-- Policy: We require the use of entire nodes for some partitions (xeon40 etc.)
-- as defined by "entirenode" in the "partitions" table.
local function check_cpus_tasks (job_desc, part_list, submit_uid, log_prefix)
	local cpus_per_task = 1		-- Default value
	-- Informational web page
	local cpucores_page="See " .. baseurl .. "#usage-of-multi-cpu-nodes"
	if job_desc.cpus_per_task ~= slurm.NO_VAL16 then
		cpus_per_task = job_desc.cpus_per_task		-- Value has been specified by job script
	end
	-- max_nodes may be unset if only min_nodes was given
	local num_nodes = job_desc.max_nodes
	if num_nodes == slurm.NO_VAL then
		num_nodes = job_desc.min_nodes
	end
	local requested_cpus = job_desc.num_tasks * cpus_per_task
	-- Loop over the (possibly multiple) partitions requested by the job:
	-- the job must satisfy the policy in every partition where it might run
	for pjob in string.gmatch(job_desc.partition, "[^,]+") do
		local p = find_partition(pjob)
		-- The check is only for non-GPU-nodes /OHN, 11-Oct-2024
		-- Submitting to 1 partial node is OK unless the partition has entirenode=1.
		-- Multi-node jobs must always use entire nodes.
		if p ~= nil and p.num_gpus == 0 and (p.entirenode > 0 or num_nodes > 1) then
			local node_cpus = num_nodes * p.numcores
			if requested_cpus ~= node_cpus then
				-- Log this job to slurmctld.log:
				slurm.log_info("%s: user %s for %u nodes in partition %s %s num_tasks=%u cpus_per_task=%u",
					log_prefix, userinfo, num_nodes, pjob, badstring, job_desc.num_tasks, cpus_per_task)
				-- Message to the user:
				slurm.log_user("NOTICE: Jobs for %u nodes in partition %s must use entire nodes!", num_nodes, pjob)
				slurm.log_user(cpucores_page)
				slurm.log_user("The %u nodes have %u CPU cores, but this job requests %u tasks with %u cpus_per_task = %u CPUs.",
					num_nodes, node_cpus, job_desc.num_tasks, cpus_per_task, requested_cpus)
				slurm.log_user(script_error)
				return slurm.ESLURM_BAD_TASK_COUNT
			end
		end
	end
	return slurm.SUCCESS
end

-- Message to users who request memory with --mem in GPU partitions
local gpu_memory_msg="Please request CPUs (-n/--ntasks, -c/--cpus-per-task) and GPUs (--gres=gpu:N or --gpus*) instead, " ..
	"and memory is allocated in proportion to the CPUs and GPUs"

-- Return the number of GPUs in a TRES string, or nil if no GPUs are requested.
-- Examples: "gres/gpu:2" -> 2, "gres/gpu:a100:2,gres/tmp:100" -> 2, "gres/gpu" -> 1, "gres/gpu:0" -> 0
local function gpus_in_tres (tres)
	if tres == nil then
		return nil
	end
	local numgpu = nil
	for item in string.gmatch(tres, "[^,]+") do
		if string.find(item, "gpu", 1, true) then
			numgpu = tonumber(string.match(item, ":(%d+)$")) or 1	-- No count means 1 GPU
		end
	end
	return numgpu
end

-- Return the total number of GPUs requested by the job, or nil if no GPUs are requested.
-- --mem is per node, so the GPU count is the total for all the job's nodes.
-- With --gpus-per-socket the number of sockets is unknown, so we count 1 socket per node (a lower bound).
local function total_gpus (job_desc)
	local num_nodes = job_desc.min_nodes
	if num_nodes == slurm.NO_VAL then
		num_nodes = 1
	end
	local num_tasks = job_desc.num_tasks
	if num_tasks == nil or num_tasks == slurm.NO_VAL then
		num_tasks = 1
	end
	local multiplier = { tres_per_job=1, tres_per_node=num_nodes, tres_per_socket=num_nodes, tres_per_task=num_tasks }
	local total = nil
	for field, mult in pairs(multiplier) do
		local numgpu = gpus_in_tres(job_desc[field])
		if numgpu ~= nil then
			total = math.max(total or 0, numgpu * mult)
		end
	end
	return total
end

-- Check if GPU and CPU partitions are used correctly:
-- Jobs in GPU partitions must request 1 or more GPUs, and jobs in CPU partitions must not request GPUs.
-- GPUs may be requested by --gres=gpu:N or --gpus-per-node (tres_per_node), --gpus (tres_per_job),
-- --gpus-per-socket (tres_per_socket) or --gpus-per-task (tres_per_task)
local function check_gpus (job_desc, part_list, submit_uid, log_prefix)
	-- Look for GPUs in all of the TRES request fields
	local gpus_requested = false
	for i, field in ipairs({ "tres_per_job", "tres_per_node", "tres_per_socket", "tres_per_task" }) do
		local numgpu = gpus_in_tres(job_desc[field])
		if numgpu ~= nil then
			if numgpu < 1 then
				-- Alert on invalid gpu count - eg: gpu:0 , gpu:p100:0
				slurm.log_info("%s: user %s %s Invalid GPU count specified in %s=%s",
					log_prefix, userinfo, badstring, field, job_desc[field])
				slurm.log_user("Invalid GPU count specified, must be greater than 0")
				slurm.log_user(script_error)
				return slurm.ESLURM_INVALID_GRES
			end
			gpus_requested = true
		end
	end
	-- Check each of the (possibly multiple) requested partitions
	for pjob in string.gmatch(job_desc.partition, "[^,]+") do
		local p = find_partition(pjob)
		if p ~= nil and p.num_gpus > 0 and not gpus_requested then
			slurm.log_info("%s: user %s %s No GPUs requested for GPU partition %s",
				log_prefix, userinfo, badstring, pjob)
			slurm.log_user("You submitted to the GPU partition %s, but you did not request any GPUs", pjob)
			slurm.log_user("Please request 1 or more GPUs with --gres=gpu:N or one of the --gpus* options")
			slurm.log_user(script_error)
			return slurm.ESLURM_INVALID_GRES
		elseif p ~= nil and p.num_gpus == 0 and gpus_requested then
			slurm.log_info("%s: user %s %s GPUs requested for CPU partition %s",
				log_prefix, userinfo, badstring, pjob)
			slurm.log_user("You requested GPUs, but the partition %s has no GPUs", pjob)
			slurm.log_user(partitions_page)
			slurm.log_user(script_error)
			return slurm.ESLURM_INVALID_GRES
		elseif pjob == small_mem_partition and gpus_requested and job_desc.min_mem_per_node ~= nil then
			-- Special case: --mem must not exceed max_mem_per_gpu times the number of GPUs
			local num_nodes = job_desc.min_nodes
			if num_nodes == slurm.NO_VAL then
				num_nodes = 1
			end
			local numgpus = total_gpus(job_desc)
			local max_mem = max_mem_per_gpu * numgpus
			if job_desc.min_mem_per_node * num_nodes > max_mem then
				slurm.log_info("%s: user %s %s --mem=%.0f MB on %u nodes exceeds %u GPUs * %.0f MB in partition %s",
					log_prefix, userinfo, badstring, job_desc.min_mem_per_node, num_nodes, numgpus, max_mem_per_gpu, pjob)
				slurm.log_user("WARNING: Some nodes in the partition %s have only 192 GB of RAM memory", pjob)
				slurm.log_user("Your job requested --mem=%.0f MB per node on %u node(s) with %u GPU(s),",
					job_desc.min_mem_per_node, num_nodes, numgpus)
				slurm.log_user("which is more than %g GB per GPU (%.0f MB in total)", max_mem_per_gpu / 1024, max_mem)
				slurm.log_user("Please submit the job to the partition %s instead, which has nodes with 768 GB RAM",
					big_mem_partition)
				slurm.log_user(script_error)
				return slurm.ESLURM_INVALID_TASK_MEMORY
			end
		end
	end
	return slurm.SUCCESS
end


-- Sets the string "userinfo" containing user, account and job information for this job
-- (a fresh value for every job, so that information from a previous job is never reused)
local function get_userinfo (job_desc, part_list, submit_uid)
	-- Note: Numbers from Slurm are floats, which Lua 5.3 tostring() prints as "1234.0", so we use %.0f
	local uid = "nil"
	if submit_uid ~= nil then
		uid = string.format("%.0f", submit_uid)
	end
	userinfo = string.format("%s(UID=%s)", tostring(job_desc.user_name), uid)
	if job_desc.account ~= nil then
		-- Otherwise the job's account is the user's default account
		userinfo = userinfo .. " account=" .. job_desc.account
	end
	userinfo = userinfo .. " job_name=" .. tostring(job_desc.name)
	return slurm.SUCCESS
end


function slurm_job_submit(job_desc, part_list, submit_uid)
	-- Arguments:
	-- job_desc (input/output) the job allocation request specifications.
	-- part_list (input) List of pointer to partitions which this user is authorized to use.
	-- submit_uid (input) user ID initiating the request.
	local log_prefix = 'slurm_job_submit'

	-- Don't block any activity from root. This may make reproduction of user errors difficult.
	if submit_uid == 0 then
		return slurm.SUCCESS
	end
	get_userinfo(job_desc, part_list, submit_uid)

	-- Loop over the function list
	-- We will call these functions in the order listed
	local functionlist = { check_arg_list, forbid_reserved_name, check_partition_unspecified, check_partition_name,
		check_interactive_job, check_big_memory,
		check_num_nodes, check_num_tasks, forbid_memory_eq_0, check_cpus_tasks, check_gpus }

	local check = slurm.SUCCESS
	for i, func in ipairs(functionlist) do
		check = func(job_desc, part_list, submit_uid, log_prefix)
		if check ~= slurm.SUCCESS then
			return check
		end
	end

	return slurm.SUCCESS
end

function slurm_job_modify(job_desc, job_ptr, part_list, modify_uid)
	-- Arguments:
	-- job_desc (input/output) the job allocation **modification request** specifications.
	-- job_ptr (input/output) slurmctld daemon's **current** data structure for the job to be modified.
	-- part_list (input) List of pointer to partitions which this user is authorized to use.
	-- modify_uid (input) user ID initiating the request.
	local log_prefix = 'slurm_job_modify'

	--Don't block/modify any update from root
	if modify_uid == nil then
		return slurm.ESLURM_USER_ID_MISSING
	elseif modify_uid == 0 then
		return slurm.SUCCESS
	end
	get_userinfo(job_desc, part_list, modify_uid)

	-- Loop over the function list no. 1 for checking job_desc
	-- We will call these functions in the order listed
	local functionlist1 = { forbid_reserved_name, forbid_memory_eq_0 }

	local check = slurm.SUCCESS
	-- Warning: Calling log_user() from slurm_job_modify() fails when using Slurm < 23.02
	-- See https://support.schedmd.com/show_bug.cgi?id=14539
	for i, func in ipairs(functionlist1) do
		check = func(job_desc, part_list, modify_uid, log_prefix)
		if check ~= slurm.SUCCESS then
			return check
		end
	end
	-- Loop over the function list no. 2 for checking job_desc as well as job_ptr
	local functionlist2 = { modify_partition, modify_num_nodes, modify_num_tasks, modify_gpu_memory }
	for i, func in ipairs(functionlist2) do
		check = func(job_desc, job_ptr, part_list, modify_uid, log_prefix)
		if check ~= slurm.SUCCESS then
			return check
		end
	end

	return slurm.SUCCESS
end
