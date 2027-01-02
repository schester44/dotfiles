-- Give side-by-side panes equal widths. WezTerm has no action for this, so
-- work out the columns from the pane positions and move each divider.
local M = {}

local act = require("wezterm").action

-- Split panes into groups along an axis ("left"/"width" or "top"/"height"),
-- cutting wherever a divider runs the full length of the group.
local function partition(panes, pos, size)
	table.sort(panes, function(a, b)
		return a[pos] < b[pos]
	end)
	local groups, stop = {}, nil
	for _, p in ipairs(panes) do
		if not stop or p[pos] >= stop then
			table.insert(groups, { start = p[pos] })
		end
		table.insert(groups[#groups], p)
		stop = math.max(stop or 0, p[pos] + p[size])
	end
	return groups, stop
end

-- Every set of side-by-side columns in the layout, outermost first.
local function column_sets(panes, out)
	local columns, stop = partition(panes, "left", "width")
	if #columns > 1 then
		columns.stop = stop
		table.insert(out, columns)
		for _, column in ipairs(columns) do
			column_sets(column, out)
		end
	else
		local rows = partition(panes, "top", "height")
		if #rows > 1 then
			for _, row in ipairs(rows) do
				column_sets(row, out)
			end
		end
	end
	return out
end

local function left_of(tab, id)
	for _, p in ipairs(tab:panes_with_info()) do
		if p.pane:pane_id() == id then
			return p.left
		end
	end
end

function M.balance(window, pane)
	local tab = window:active_tab()
	tab:set_zoomed(false)

	local function move(p, delta)
		p.pane:activate()
		window:perform_action(act.AdjustPaneSize({ delta > 0 and "Right" or "Left", math.abs(delta) }), p.pane)
	end

	-- AdjustPaneSize moves the divider of the nearest enclosing split, which may
	-- be on either side of the pane, so nudge panes until the right one moves.
	local function move_divider(columns, i, target)
		local id = columns[i + 1][1].pane:pane_id()
		local before = left_of(tab, id)
		local delta = target - before
		if delta == 0 then
			return false
		end
		local step = delta > 0 and 1 or -1
		for _, column in ipairs({ columns[i], columns[i + 1] }) do
			for _, p in ipairs(column) do
				move(p, step)
				if left_of(tab, id) == before + step then
					if delta ~= step then
						move(p, delta - step)
					end
					return true
				end
				move(p, -step)
			end
		end
		return false
	end

	-- A divider between two groups that are each split again (a|b | c|d) is not
	-- the nearest one to any pane, so it can't be moved. Leave it where it is and
	-- balance the columns on each side of it.
	local fixed = {}

	local function balance_columns(columns)
		local moved = false
		local first = 1
		for last = 1, #columns do
			local next_column = columns[last + 1]
			if not next_column or fixed[next_column[1].pane:pane_id()] then
				local start = columns[first].start
				local stop = next_column and next_column.start - 1 or columns.stop
				local count = last - first + 1
				local cells = stop - start - (count - 1)
				for i = 1, count - 1 do
					local target = start + math.floor(cells * i / count) + i
					local id = columns[first + i][1].pane:pane_id()
					if move_divider(columns, first + i - 1, target) then
						moved = true
					elseif left_of(tab, id) ~= target then
						fixed[id] = true
						return true
					end
				end
				first = last + 1
			end
		end
		return moved
	end

	-- Moving one divider can shift others, so repeat until nothing moves.
	for _ = 1, 10 do
		local moved = false
		for n = 1, #column_sets(tab:panes_with_info(), {}) do
			local columns = column_sets(tab:panes_with_info(), {})[n]
			if columns then
				moved = balance_columns(columns) or moved
			end
		end
		if not moved then
			break
		end
	end

	pane:activate()
end

return M
