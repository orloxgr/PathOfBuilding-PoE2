describe("TestGemSelectControl", function()
	before_each(function()
		newBuild()
		build.skillsTab:PasteSocketGroup("Fireball 20/0  1")
		runCallback("OnFrame")
	end)

	local function getGemSelect()
		return build.skillsTab.gemSlots[1].nameSpec
	end

	local function selectTemporaryGem(control, gemName)
		control:OnFocusGained()
		control.buf = gemName
		control:BuildList(control.buf)
		control.selIndex = 1
		control:UpdateGem(false, false, false)
		assert.are.equal(gemName, build.skillsTab.displayGroup.gemList[1].nameSpec)
	end

	it("can preview Squire commands without replacing the selected skill", function()
		local control = getGemSelect()
		local calcFunc = build.calcsTab:GetMiscCalculator()
		for _, command in ipairs({ "ShieldWall", "Warcry", "LeapSlam" }) do
			local gem = data.gems["Metadata/Items/Gems/SkillGemCommandSquire" .. command]
			local output = control:CalcOutputWithThisGem(calcFunc, gem, false)
			assert.is_table(output)
			assert.are.equal("Fireball", build.skillsTab.displayGroup.gemList[1].gemData.name)
		end
	end)

	it("queues DPS sorting with PoE2's fast calculation options", function()
		local control = getGemSelect()
		assert.is_false(control.dpsBuildFlag)

		control:OnFocusGained()

		assert.is_true(control.dpsBuildFlag)
		assert.is_table(control.sortCache.pendingGems)
		assert.same({
			nodeAlloc = true,
			requirementsItems = true,
			requirementsGems = true,
			skipEHP = true,
			fullDPSOnly = false,
		}, control.sortCache.fastCalcOptions)
	end)

	it("compares Kaom's Madness with the selected fissure overlap scenario without changing the socket group", function()
		newBuild()
		build.itemsTab:CreateDisplayItemFromRaw("Rarity: Normal\nWooden Club")
		build.itemsTab:AddDisplayItem()
		build.configTab.input.customMods = "Adds 1000 to 1000 Physical Damage"
		build.configTab.input.enemyArmour = 0
		build.configTab:BuildModList()
		build.skillsTab:PasteSocketGroup("Earthshatter 20/0  1")
		runCallback("OnFrame")
		build.calcsTab:BuildOutput()
		runCallback("OnFrame")

		local group = build.skillsTab.displayGroup
		local originalGem = group.gemList[1]
		local control = build.skillsTab.gemSlots[2].nameSpec
		local kaomGem = data.gems["Metadata/Items/Gems/SkillGemKaomsMadnessSupport"]
		local kaomId = "Default:" .. kaomGem.id
		local fieldControl = build.skillsTab.controls.sortGemsByDPSFieldControl
		for _, scenario in ipairs({
			{ field = "CombinedDPS", ratio = 0.64, color = "^xFF4422" },
			{ field = "SingleTargetDPSMin", ratio = 1.28, color = "^x228866" },
			{ field = "SingleTargetDPSMax", ratio = 2.56, color = "^x228866" },
		}) do
			for index, option in ipairs(fieldControl.list) do
				if option.type == scenario.field then
					fieldControl:SetSel(index)
				end
			end
			assert.are.equal(scenario.field, build.skillsTab.sortGemsByDPSField)
			control:UpdateSortCache()
			assert.is_true(control.sortCache.canSupport[kaomId])
			control.sortCache.pendingGems = { kaomId }
			control:BuildList("Kaom")
			local builder = coroutine.create(function() control:DPSBuilder() end)
			while coroutine.status(builder) ~= "dead" do
				local ok, err = coroutine.resume(builder)
				assert.is_true(ok, err)
			end
			assert.are.near(scenario.ratio, control.sortCache.dps[kaomId] / control.sortCache.baseDPS, 0.002)
			assert.are.equal(scenario.color, control.sortCache.dpsColor[kaomId])
			assert.are.equal(originalGem, group.gemList[1])
			assert.are.equal(1, #group.gemList)
		end

		-- Both sides of the comparison include the allocated fissure passives.
		for _, nodeId in ipairs({ 1155, 35220 }) do -- Devastation, Ruination
			build.spec.allocNodes[nodeId] = build.spec.nodes[nodeId]
		end
		build.buildFlag = true
		runCallback("OnFrame")
		build.calcsTab:BuildOutput()
		runCallback("OnFrame")
		local calcFunc, calcBase = build.calcsTab:GetMiscCalculator()
		local output = control:CalcOutputWithThisGem(calcFunc, kaomGem, false)
		assert.are.near(1.69, calcBase.SingleTargetMinHits, 0.001)
		assert.are.near(calcBase.AverageDamage * 1.69, calcBase.SingleTargetDamageMin, 0.001)
		assert.are.equal(2, output.SingleTargetMinHits)
		assert.are.near(output.AverageDamage * 2, output.SingleTargetDamageMin, 0.001)
		assert.are.near(5.59, output.SingleTargetOverlapHits, 0.001)
		control.tooltip:Clear()
		control:AddGemTooltip({ gemData = kaomGem, level = 1, quality = 0 })
		for _, line in ipairs(control.tooltip.lines) do
			assert.is_nil(line.text and line.text:find("Single-target", 1, true))
		end
		control.tooltip:AddSeparator(10)
		build:AddStatComparesToTooltip(control.tooltip, calcBase, output, "Selecting this gem will give you:")
		local lines = { }
		for _, line in ipairs(control.tooltip.lines) do
			if line.text then
				lines[#lines + 1] = line.text
				if line.text:find("Single-target", 1, true) then
					assert.is_truthy(line.text:find("%%"))
				end
			end
		end
		local text = table.concat(lines, "\n")
		assert.is_truthy(text:find(colorCodes.NEGATIVE .. formatNumSep(string.format("%+.1f", output.SingleTargetDamageMin - calcBase.SingleTargetDamageMin)) .. " Single-target Damage (min)", 1, true))
		assert.is_truthy(text:find(colorCodes.POSITIVE .. formatNumSep(string.format("%+.1f", output.SingleTargetDPSMax - calcBase.SingleTargetDPSMax)) .. " Single-target Hit DPS (max model)", 1, true))
		assert.is_true(text:find("Single-target Damage (min)", 1, true) < text:find("Attack Rate", 1, true))
		assert.is_true(text:find("Single-target Hit DPS (max model)", 1, true) < text:find("AoE Radius", 1, true))
		assert.are.equal(originalGem, group.gemList[1])
		assert.are.equal(1, #group.gemList)

		-- Hovering the equipped support compares it with no support in this socket.
		group.gemList[2] = { nameSpec = "Kaom's Madness", level = 1, quality = 0, enabled = true, count = 1 }
		build.skillsTab:ProcessSocketGroup(group)
		build.buildFlag = true
		runCallback("OnFrame")
		build.calcsTab:BuildOutput()
		runCallback("OnFrame")
		calcFunc, calcBase = build.calcsTab:GetMiscCalculator()
		local equippedGem = group.gemList[2]
		local displayGemList = group.displayGemList
		local withoutGem, withGem, header = control:CalcTooltipComparison(calcFunc, calcBase, kaomGem, false)
		assert.are.equal("^7With this support versus without it:", header)
		assert.are.near(output.SingleTargetDPSMin, withGem.SingleTargetDPSMin, 0.001)
		assert.are.near(output.SingleTargetDPSMax, withGem.SingleTargetDPSMax, 0.001)
		assert.are.near(withoutGem.AverageDamage * 1.69, withoutGem.SingleTargetDamageMin, 0.001)
		assert.is_true(withGem.SingleTargetDPSMax > withoutGem.SingleTargetDPSMax)
		assert.are.equal(equippedGem, group.gemList[2])
		assert.is_true(equippedGem.enabled)
		assert.are.equal(displayGemList, group.displayGemList)
		control.tooltip:Clear()
		build:AddStatComparesToTooltip(control.tooltip, withoutGem, withGem, header)
		local foundMax
		for _, line in ipairs(control.tooltip.lines) do
			foundMax = foundMax or line.text and line.text:find(colorCodes.POSITIVE, 1, true) and line.text:find("Single-target Hit DPS (max model)", 1, true)
		end
		assert.is_truthy(foundMax)
		local ok = pcall(function()
			control:CalcTooltipComparison(function() error("calculation failed") end, calcBase, kaomGem, false)
		end)
		assert.is_false(ok)
		assert.is_true(equippedGem.enabled)
		assert.are.equal(displayGemList, group.displayGemList)
		equippedGem.enabled = false
		local disabledBase, enabledPreview = control:CalcTooltipComparison(calcFunc, withoutGem, kaomGem, false)
		assert.are.equal(withoutGem, disabledBase)
		assert.are.near(withGem.SingleTargetDPSMax, enabledPreview.SingleTargetDPSMax, 0.001)
		assert.is_false(equippedGem.enabled)
		assert.are.equal(displayGemList, group.displayGemList)
	end)

	it("keeps the current gem selected when the DPS list is resorted", function()
		local control = getGemSelect()
		control:OnFocusGained()
		control.buf = control.buf:lower()
		control.selIndex = 0

		control:SortCurrentList()

		local selectedGem = control.gems[control.list[control.selIndex]]
		assert.is_not_nil(selectedGem)
		assert.are.equal("fireball", selectedGem.name:lower())
	end)

	it("waits for the hover selection to settle before calculating its tooltip", function()
		local control = getGemSelect()
		control.hoverSel = 2

		assert.is_false(control:IsHoverSelectionReady())
		assert.is_false(control:IsHoverSelectionReady())
		assert.is_true(control:IsHoverSelectionReady())

		control.hoverSel = 3
		assert.is_false(control:IsHoverSelectionReady())
		control.hoverSel = nil
		assert.is_false(control:IsHoverSelectionReady())
		assert.is_nil(control.lastHoverSel)
		assert.are.equal(0, control.hoverFrameCount)
	end)

	it("restores the existing gem when selection is cancelled with Escape", function()
		local control = getGemSelect()
		selectTemporaryGem(control, "Spark")

		control:OnKeyDown("ESCAPE")

		assert.are.equal("Fireball", control.buf)
		assert.are.equal("Fireball", build.skillsTab.displayGroup.gemList[1].nameSpec)
	end)

	it("restores the existing gem when the control loses focus", function()
		local control = getGemSelect()
		selectTemporaryGem(control, "Spark")

		control:OnFocusLost()

		assert.are.equal("Fireball", control.buf)
		assert.are.equal("Fireball", build.skillsTab.displayGroup.gemList[1].nameSpec)
	end)

	it("restores the existing gem when clicking outside the dropdown", function()
		local control = getGemSelect()
		selectTemporaryGem(control, "Spark")
		control.IsMouseOver = function()
			return false
		end

		control:OnKeyDown("LEFTBUTTON")

		assert.are.equal("Fireball", control.buf)
		assert.are.equal("Fireball", build.skillsTab.displayGroup.gemList[1].nameSpec)
	end)
end)
