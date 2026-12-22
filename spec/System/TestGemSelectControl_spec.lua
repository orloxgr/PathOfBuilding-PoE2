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
		local kaomId = "Default:Metadata/Items/Gems/SkillGemKaomsMadnessSupport"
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

		-- The equipped gem has no selection delta, but must still show its skill's damage.
		group.gemList[2] = { nameSpec = "Kaom's Madness", level = 1, quality = 0, enabled = true, count = 1 }
		build.skillsTab:ProcessSocketGroup(group)
		build.buildFlag = true
		runCallback("OnFrame")
		build.calcsTab:BuildOutput()
		runCallback("OnFrame")
		local calcFunc, calcBase = build.calcsTab:GetMiscCalculator()
		local output = control:CalcOutputWithThisGem(calcFunc, group.gemList[2].gemData, false)
		assert.are.near(calcBase.SingleTargetDPSMax, output.SingleTargetDPSMax, 0.001)
		for _, previewOutput in ipairs({ output, false }) do
			control.tooltip:Clear()
			control:AddGemTooltip(group.gemList[2], true, previewOutput or nil)
			local text = ""
			for _, line in ipairs(control.tooltip.lines) do
				text = text .. (line.text or "") .. "\n"
			end
			assert.is_truthy(text:find("Main skill: Earthshatter (Slam)", 1, true))
			for _, stat in ipairs({
				{ label = "Damage (min +1)", field = "SingleTargetDamageMin" },
				{ label = "Damage (max model)", field = "SingleTargetDamageMax" },
				{ label = "Hit DPS (min +1)", field = "SingleTargetDPSMin" },
				{ label = "Hit DPS (max model)", field = "SingleTargetDPSMax" },
			}) do
				assert.is_truthy(text:find(string.format("Single-target %s: %.1f", stat.label, output[stat.field]), 1, true))
			end
			assert.is_truthy(text:find("Configuration > Enemy Stats", 1, true))
			assert.is_truthy(text:find("full overlap", 1, true))
		end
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
