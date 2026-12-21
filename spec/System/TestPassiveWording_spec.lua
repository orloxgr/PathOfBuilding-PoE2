describe("TestPassiveWording", function()
	local function recalc()
		build.configTab:BuildModList()
		build.modFlag = true
		build.buildFlag = true
		runCallback("OnFrame")
		build.calcsTab:BuildOutput()
		runCallback("OnFrame")
		return build.calcsTab.mainOutput
	end

	local function equipItem(slotName, raw)
		build.itemsTab:CreateDisplayItemFromRaw(raw)
		local item = build.itemsTab.displayItem
		build.itemsTab:AddDisplayItem()
		build.itemsTab.slots[slotName]:SetSelItemId(item.id)
		build.itemsTab:PopulateSlots()
		recalc()
		return item
	end

	local function allocNode(nodeId)
		local node = build.spec.nodes[nodeId]
		assert.is_not_nil(node)
		build.spec.allocNodes[nodeId] = node
		return node
	end

	local function setMainSkill(socketGroupText, activeSkillIndex, statSet)
		build.skillsTab:PasteSocketGroup(socketGroupText)
		build.mainSocketGroup = #build.skillsTab.socketGroupList
		local group = build.skillsTab.socketGroupList[build.mainSocketGroup]
		if activeSkillIndex then
			group.mainActiveSkill = activeSkillIndex
		end
		if statSet then
			group.gemList[1].statSet = statSet
		end
		return recalc()
	end

	local function resetBuild()
		newBuild()
		build.characterLevelAutoMode = false
		runCallback("OnFrame")
	end

	before_each(function()
		resetBuild()
	end)

	it("keeps ordinary damage separate from explicit single-target overlap scenarios", function()
		equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
		build.configTab.input.enemyArmour = 0
		local base = setMainSkill("Earthshatter 20/0  1")
		local baseDamage = base.AverageDamage
		assert.are.equal(1, base.SingleTargetMinHits)
		assert.are.near(baseDamage, base.SingleTargetDamageMin, 0.001)
		allocNode(1155) -- Devastation
		allocNode(35220) -- Ruination
		allocNode(30118) -- Fissure Duration
		local out = recalc()
		assert.are.near(1.3, out.FissureCount, 0.0001)
		assert.are.near(0.3, out.AdditionalFissureBranches, 0.0001)
		assert.are.near(8.8, out.Duration, 0.034)
		assert.are.near(baseDamage, out.AverageDamage, 0.001)
		assert.are.near(base.TotalDPS, out.TotalDPS, 0.001)
		assert.are.near(baseDamage * 1.69, out.SingleTargetDamageMin, 0.001)
		assert.are.near(baseDamage * 1.69, out.SingleTargetDamageMax, 0.001)

		local tooltip = new("Tooltip"):Tooltip()
		build:AddStatComparesToTooltip(tooltip, base, out, "Allocating these nodes will give you:")
		local text = { }
		for _, line in ipairs(tooltip.lines) do
			table.insert(text, line.text)
		end
		text = table.concat(text, "\n")
		assert.is_not_nil(text:find("+0.30 Avg. Primary Fissures", 1, true))
		assert.is_not_nil(text:find("+0.30 Avg. Extra Branches per Fissure", 1, true))
		assert.is_not_nil(text:find("Fissure Skill Duration", 1, true))
		assert.is_not_nil(text:find("Single-target Hit DPS (max model)", 1, true))
		assert.is_not_nil(text:find("Min model: one base hit + one additional hit", 1, true))
		assert.is_not_nil(text:find("branch multiplicity is not verified", 1, true))

		tooltip:Clear()
		build:AddStatComparesToTooltip(tooltip, out, base, "Unallocating these nodes will give you:")
		local hasBranchLoss = false
		for _, line in ipairs(tooltip.lines) do
			hasBranchLoss = hasBranchLoss or line.text:find("-0.30 Avg. Extra Branches per Fissure", 1, true) ~= nil
		end
		assert.is_true(hasBranchLoss)

		build.configTab.input.customMods = "125% Surpassing Chance to create an additional Fissure\n125% Surpassing Chance for Fissures to Branch an additional time"
		out = recalc()
		assert.are.near(2.55, out.FissureCount, 0.0001)
		assert.are.near(1.55, out.AdditionalFissureBranches, 0.0001)
		out = setMainSkill("Earthshatter 20/0  1\nUpheaval 1/0  1")
		assert.are.near(3.55, out.FissureCount, 0.0001)
		build.configTab.input.fissureBranchHits = 0
		out = recalc()
		assert.are.near(out.AverageDamage * out.FissureCount, out.SingleTargetDamageMax, 0.001)
		build.configTab.input.fissureBranchHits = 10
		out = setMainSkill("Earthshatter 20/0  1", nil, { EarthshatterPlayer = 2 })
		assert.are.equal(9, out.SingleTargetOverlapHits)
		assert.are.equal(2, out.SingleTargetMinHits)
		assert.are.near(out.AverageDamage * 2, out.SingleTargetDamageMin, 0.001)
		assert.are.near(out.AverageDamage * 9, out.SingleTargetDamageMax, 0.001)
		local unmitigated = out.SingleTargetDamageMax
		build.configTab.input.enemyArmour = 10000
		out = recalc()
		assert.is_true(out.SingleTargetDamageMax < unmitigated)
		assert.are.near(out.AverageDamage * 9, out.SingleTargetDamageMax, 0.001)
		out = setMainSkill("Sunder 20/0  1")
		assert.are.near(out.AverageDamage * 2, out.SingleTargetDamageMin, 0.001)
		assert.is_true(out.SingleTargetDamageMax > out.SingleTargetDamageMin)
		build.configTab.input.fissureBranchHits = 0
		build.configTab.input.customMods = "4870% Surpassing Chance to create an additional Fissure"
		out = recalc()
		assert.are.near(50, out.SingleTargetOverlapHits, 0.0001)
		assert.are.equal(2, out.SingleTargetMinHits)
		assert.are.near(out.AverageDamage * 2, out.SingleTargetDamageMin, 0.001)
		assert.are.near(out.TotalDPS * 2, out.SingleTargetDPSMin, 0.001)
		assert.are.near(out.AverageDamage * 50, out.SingleTargetDamageMax, 0.001)
		out = setMainSkill("Sunder 20/0  1", nil, { SunderPlayer = 2 })
		assert.is_nil(out.SingleTargetDamageMax) -- Shockwaves require other enemies to originate from.
		out = setMainSkill("Mace Strike 20/0  1")
		assert.is_nil(out.FissureCount)
		assert.is_nil(out.AdditionalFissureBranches)
		assert.is_nil(out.SingleTargetDamageMax)
	end)

	it("compares global Warcry recovery while an attack is selected", function()
		equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
		build.configTab.input.customMods = "+1000 to maximum Life\n+1000 to maximum Mana"
		local base = setMainSkill("Earthshatter 20/0  1")
		allocNode(1169) -- Urgent Call
		local out = recalc()
		assert.are.equal(math.floor(out.Life * 0.02), out.LifeRecoveredOnWarcry)
		assert.are.equal(math.floor(out.Mana * 0.02), out.ManaRecoveredOnWarcry)
		local tooltip = new("Tooltip"):Tooltip()
		assert.is_true(build:AddStatComparesToTooltip(tooltip, base, out, "Allocating:") > 0)
		local found = false
		for _, line in ipairs(tooltip.lines) do
			found = found or line.text:find("Life Recovered per Warcry", 1, true) ~= nil
		end
		assert.is_true(found)
	end)

	it("compares Crushing Blows without assuming the enemy is always Primed", function()
		equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
		local base = setMainSkill("Earthshatter 20/0  1")
		allocNode(59372) -- Crushing Impacts
		local out = recalc()
		assert.are.equal(100, out.HeavyStunOnPrimedChance)
		assert.is_nil(out.HeavyStunOnPrimedHit)
		assert.are.near(base.AverageDamage, out.AverageDamage, 0.001)
		local tooltip = new("Tooltip"):Tooltip()
		build:AddStatComparesToTooltip(tooltip, base, out, "Allocating:")
		local found = false
		for _, line in ipairs(tooltip.lines) do
			found = found or line.text:find("Heavy Stun on Primed Enemies", 1, true) ~= nil
		end
		assert.is_true(found)
	end)

	describe("distance-based close-range passives", function()
		it("applies In Your Face and small melee nodes only within 2 metres and only to melee hits", function()
			for _, nodeId in ipairs({ 57379, 8800, 39190 }) do
				local node = build.spec.tree.nodes[nodeId]
				assert.is_not_nil(node)
				assert.is_nil(node.unknown)
				assert.is_nil(node.extra)
			end

			equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
			build.configTab.input.enemyDistance = 20
			local baseCloseOut = setMainSkill("Rolling Slam 20/0  1", nil, { RollingSlamPlayer = 2 }) -- First Slam
			local baseSkill = build.calcsTab.mainEnv.player.mainSkill
			local baseDamageInc = baseSkill.skillModList:Sum("INC", baseSkill.skillCfg, "Damage")

			build.configTab.input.enemyDistance = 21
			local baseFarOut = recalc()

			allocNode(57379) -- In Your Face (40%)
			allocNode(8800)  -- Melee Damage (15%)

			build.configTab.input.enemyDistance = 20
			local closeOut = recalc()
			local closeSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(baseDamageInc + 55, closeSkill.skillModList:Sum("INC", closeSkill.skillCfg, "Damage"))
			assert.is_true(closeOut.AverageDamage > baseCloseOut.AverageDamage)

			build.configTab.input.enemyDistance = 21
			local farOut = recalc()
			local farSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(baseDamageInc, farSkill.skillModList:Sum("INC", farSkill.skillCfg, "Damage"))
			assert.are.equals(baseFarOut.AverageDamage, farOut.AverageDamage)

			-- Does not apply to non-melee spell hits even within 2 metres
			build.configTab.input.enemyDistance = 20
			setMainSkill("Fireball 20/0  1")
			local spellSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(0, spellSkill.skillModList:Sum("INC", spellSkill.skillCfg, "Damage"))
		end)

		it("scales Viciousness attack speed by nearby enemies only within 2 metres", function()
			local node = build.spec.tree.nodes[65193]
			assert.is_not_nil(node)
			assert.is_nil(node.unknown)
			assert.is_nil(node.extra)

			equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
			local baseOut = setMainSkill("Rolling Slam 20/0  1")
			local baseSpeed = baseOut.Speed

			allocNode(65193) -- Viciousness (3% Attack Speed per Enemy within 2 metres)
			build.configTab.input.multiplierNearbyEnemies = 4
			build.configTab.input.enemyDistance = 20
			local closeOut = recalc()
			local closeSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(12, closeSkill.skillModList:Sum("INC", closeSkill.skillCfg, "Speed"))
			assert.is_true(closeOut.Speed > baseSpeed)

			build.configTab.input.enemyDistance = 21
			local farOut = recalc()
			local farSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(0, farSkill.skillModList:Sum("INC", farSkill.skillCfg, "Speed"))
			assert.are.equals(baseSpeed, farOut.Speed)

			build.configTab.input.enemyDistance = 20
			build.configTab.input.multiplierNearbyEnemies = 0
			local zeroOut = recalc()
			assert.are.equals(baseSpeed, zeroOut.Speed)
		end)
	end)

	describe("Sniper arrow critical damage bonus distance ramp", function()
		it("ramps Critical Damage Bonus for arrow skills from 3.5 metres to 7 metres and ignores non-arrows", function()
			local node = build.spec.tree.nodes[11526]
			assert.is_not_nil(node)
			assert.is_nil(node.unknown)
			assert.is_nil(node.extra)
			assert.is_true(node.mods[2] and node.mods[2].combined == true)

			equipItem("Weapon 1", "Rarity: Normal\nCrude Bow")
			setMainSkill("Lightning Arrow 20/0  1")
			allocNode(11526) -- Sniper

			build.configTab.input.enemyDistance = 35
			local nearOut = recalc()
			local nearSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(0, nearSkill.skillModList:Sum("INC", nearSkill.skillCfg, "CritMultiplier"))
			assert.are.equals(2, nearOut.CritMultiplier)

			build.configTab.input.enemyDistance = 52.5
			local midOut = recalc()
			local midSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(25, midSkill.skillModList:Sum("INC", midSkill.skillCfg, "CritMultiplier"))
			assert.are.equals(2.25, midOut.CritMultiplier)

			build.configTab.input.enemyDistance = 70
			local farOut = recalc()
			local farSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(50, farSkill.skillModList:Sum("INC", farSkill.skillCfg, "CritMultiplier"))
			assert.are.equals(2.5, farOut.CritMultiplier)

			-- Does not apply to non-arrow skills at 7 metres
			setMainSkill("Fireball 20/0  1")
			local spellSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(0, spellSkill.skillModList:Sum("INC", spellSkill.skillCfg, "CritMultiplier"))
		end)
	end)

	describe("totem limit passives", function()
		it("applies Ancestral Artifice only to melee attack totems without stray ModFlag.Melee", function()
			local node = build.spec.tree.nodes[26339]
			assert.is_not_nil(node)
			assert.is_nil(node.mods[1].extra)
			assert.are.equals(1, #node.mods[1].list)
			assert.are.equals("ActiveTotemLimit", node.mods[1].list[1].name)
			assert.are.equals(0, node.mods[1].list[1].flags)

			equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
			local baseMeleeOut = setMainSkill("Shockwave Totem 20/0  1", 2)
			local baseLimit = baseMeleeOut.ActiveTotemLimit
			allocNode(26339)
			local meleeOut = recalc()
			assert.are.equals(baseLimit + 1, meleeOut.ActiveTotemLimit)

			-- Does not apply to spell totems
			resetBuild()
			local baseSpellOut = setMainSkill("Dark Effigy 20/0  1")
			allocNode(26339)
			local spellOut = recalc()
			assert.are.equals(baseSpellOut.ActiveTotemLimit, spellOut.ActiveTotemLimit)

			-- Does not apply to ranged ballista totems (select Ballista Bolt attack skill to exercise SkillType.Melee)
			resetBuild()
			equipItem("Weapon 1", "Rarity: Normal\nMakeshift Crossbow")
			local baseBallistaOut = setMainSkill("Artillery Ballista 20/0  1", 2)
			allocNode(26339)
			local ballistaOut = recalc()
			assert.are.equals(baseBallistaOut.ActiveTotemLimit, ballistaOut.ActiveTotemLimit)
		end)

		it("applies Artillery Strike only to ballista totems", function()
			local node = build.spec.tree.nodes[58817]
			assert.is_not_nil(node)
			assert.is_nil(node.unknown)
			assert.is_nil(node.extra)

			equipItem("Weapon 1", "Rarity: Normal\nMakeshift Crossbow")
			local baseBallistaOut = setMainSkill("Artillery Ballista 20/0  1")
			allocNode(58817)
			local ballistaOut = recalc()
			assert.are.equals(baseBallistaOut.ActiveTotemLimit + 1, ballistaOut.ActiveTotemLimit)

			-- Does not apply to non-ballista totems
			resetBuild()
			equipItem("Weapon 1", "Rarity: Normal\nWooden Club")
			local baseMeleeOut = setMainSkill("Shockwave Totem 20/0  1")
			allocNode(58817)
			local meleeOut = recalc()
			assert.are.equals(baseMeleeOut.ActiveTotemLimit, meleeOut.ActiveTotemLimit)
		end)
	end)

	describe("Crystallised Immunities support-gem colour majority", function()
		local function checkImmunities(supportGroup)
			resetBuild()
			allocNode(5332)
			if supportGroup then
				build.skillsTab:PasteSocketGroup(supportGroup)
			end
			local out = recalc()
			local modDB = build.calcsTab.mainEnv.player.modDB
			return {
				ignite = modDB:Flag(nil, "IgniteImmune"),
				shock = modDB:Flag(nil, "ShockImmune"),
				chill = modDB:Flag(nil, "ChillImmune"),
				igniteAvoid = out.IgniteAvoidChance,
				shockAvoid = out.ShockAvoidChance,
				chillAvoid = out.ChillAvoidChance,
			}
		end

		it("grants immunity matching strict red, green, or blue support majority and none on ties", function()
			local node = build.spec.tree.nodes[5332]
			assert.is_not_nil(node)
			assert.is_nil(node.unknown)
			assert.is_nil(node.extra)

			local none = checkImmunities(nil)
			assert.is_nil(none.ignite)
			assert.is_nil(none.shock)
			assert.is_nil(none.chill)

			local red = checkImmunities("Fireball 20/0  1\nExecute I 1/0  1\nFire Attunement 1/0  1\nSurprise Attack 1/0  1")
			assert.is_true(red.ignite)
			assert.are.equals(100, red.igniteAvoid)
			assert.is_nil(red.shock)
			assert.is_nil(red.chill)

			local green = checkImmunities("Fireball 20/0  1\nSurprise Attack 1/0  1\nPierce I 1/0  1\nExecute I 1/0  1")
			assert.is_nil(green.ignite)
			assert.is_true(green.shock)
			assert.are.equals(100, green.shockAvoid)
			assert.is_nil(green.chill)

			local blue = checkImmunities("Fireball 20/0  1\nRapid Casting I 1/0  1\nMagnified Area I 1/0  1\nExecute I 1/0  1")
			assert.is_nil(blue.ignite)
			assert.is_nil(blue.shock)
			assert.is_true(blue.chill)
			assert.are.equals(100, blue.chillAvoid)

			local tied = checkImmunities("Fireball 20/0  1\nExecute I 1/0  1\nSurprise Attack 1/0  1")
			assert.is_nil(tied.ignite)
			assert.is_nil(tied.shock)
			assert.is_nil(tied.chill)
		end)
	end)

	describe("Climate Change against Frozen targets", function()
		it("grants Cold Damage as Extra Fire Damage only when the enemy is Frozen", function()
			local node = build.spec.tree.nodes[4627]
			assert.is_not_nil(node)
			assert.is_nil(node.unknown)
			assert.is_nil(node.extra)

			setMainSkill("Ice Nova 20/0  1")
			allocNode(4627)

			local unfrozenOut = recalc()
			local unfrozenSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(0, unfrozenSkill.skillModList:Sum("BASE", unfrozenSkill.skillCfg, "ColdDamageGainAsFire"))
			assert.are.equals(0, unfrozenOut.FireMin)

			build.configTab.input.conditionEnemyFrozen = true
			local frozenOut = recalc()
			local frozenSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(25, frozenSkill.skillModList:Sum("BASE", frozenSkill.skillCfg, "ColdDamageGainAsFire"))
			assert.is_true(frozenOut.FireMin > 0)
		end)
	end)

	describe("shield movement speed penalty while Blocking", function()
		it("reduces Movement Speed Penalty on ActiveBlock skills and ignores non-blocking skills", function()
			for _, nodeId in ipairs({ 16620, 21161, 58088 }) do
				local node = build.spec.tree.nodes[nodeId]
				assert.is_not_nil(node)
				assert.is_nil(node.unknown)
				assert.is_nil(node.extra)
			end

			equipItem("Weapon 2", "Rarity: Normal\nSplintered Tower Shield")
			local baseBlockOut = setMainSkill("Resonating Shield 20/0  1")
			assert.is_true(math.abs(baseBlockOut.MovementSpeedWhileUsingSkillPercent - 50) < 1e-6)

			allocNode(16620) -- 10% reduced
			allocNode(21161) -- 10% reduced
			allocNode(58088) -- 5% reduced
			local reducedBlockOut = recalc()
			local blockSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(-25, blockSkill.skillModList:Sum("INC", blockSkill.skillCfg, "MovementSpeedPenalty"))
			assert.is_true(math.abs(reducedBlockOut.MovementSpeedWhileUsingSkillPercent - 62.5) < 1e-6)

			-- Does not apply to non-ActiveBlock skills usable while moving
			resetBuild()
			local baseSpellOut = setMainSkill("Ice Nova 20/0  1")
			allocNode(16620)
			local spellOut = recalc()
			local spellSkill = build.calcsTab.mainEnv.player.mainSkill
			assert.are.equals(0, spellSkill.skillModList:Sum("INC", spellSkill.skillCfg, "MovementSpeedPenalty"))
			assert.are.equals(baseSpellOut.MovementSpeedWhileUsingSkillPercent, spellOut.MovementSpeedWhileUsingSkillPercent)
		end)
	end)
end)
