extends "res://maps/isg_museum/tools/verify_contract.gd"

func _run() -> void:
	var data := preload("res://maps/isg_museum/scripts/museum_contract.gd")
	var counts := [0,0,0,0]
	var repeats := 0
	var last := -1
	for i in 10000:
		var index := data.sample_contract_index()
		counts[index] += 1
		if last == index:
			repeats += 1
		last = index
	check(counts.all(func(n): return n > 2200 and n < 2800),"Independent draws sample all four contracts at approximately 25 percent")
	check(repeats > 1500,"Sampling permits consecutive duplicate contracts instead of excluding previous pick")
	var answer_positions := {}
	for variant in 4:
		fixture_contract_index = variant
		await fresh()
		var expected: Dictionary = data.CONTRACTS[variant]
		check(contract.contract_info == expected and contract.selected_ids == expected.targets,"Variant %d supplies its own targets, event, time and registrant"%(variant+1))
		var expansion := level.get_node("NavigationRegion3D/ServiceExpansion")
		check(not expansion.has_node("EventPoster") and not expansion.has_node("ReceptionNotice") and expansion.has_node("WallMap"), "Removed clue props and retained wall map")
		var teammate := level.get_node("NavigationRegion3D/Teammate")
		check(teammate.position.x > 19.5 and teammate.position.z > 30 and teammate.position.z < 33,"N0 stands to right of entrance clear of main doorway")
		await aim(teammate,Vector3(20.5,0,33))
		await press_e()
		var paper := get_first_node_in_group("museum_contract_ui")
		await frames(8)
		check(paper.dialogue.visible and not paper.panel.visible, "NPC stays visible while talking")
		await press_e()
		await press_e()
		await press_e()
		var selected_before: Array = contract.selected_ids.duplicate()
		var ticket: String = contract.ticket_number
		check(ticket.length()==4 and int(ticket)>=1000 and int(ticket)<=9999, "Event ticket has four digits")
		var rope_first := variant % 2 == 0
		objectives.complete(&"take_rope" if rope_first else &"take_key")
		objectives.complete(&"take_key" if rope_first else &"take_rope")
		var selected_tool: int = player.selected_tool
		await press_key(KEY_J)
		var plan := ""
		for line in paper.content.get_children():
			if line is Label:
				plan += line.text + "\n"
		check(plan.contains("[2] chọn chìa khóa" if rope_first else "[1] chọn chìa khóa")
			and plan.contains("[1] chọn dây" if rope_first else "[2] chọn dây"),
			"Action plan gives both slots in pickup order")
		await press_key(KEY_K)
		check(paper.visible and root.get_visible_rect().encloses(paper.panel.get_global_rect()), "Dossier fits viewport")
		var ui := expansion.get_node("ServiceUi")
		var documents := level.get_node("MuseumDocumentBar")
		check(documents.buttons[0].mouse_filter == Control.MOUSE_FILTER_STOP, "Ticket icon accepts clicks with the mission open")
		documents.buttons[0].pressed.emit()
		await frames(2)
		var text: String = ui.question.text
		check(ui.visible and not paper.visible and not contract.has_ticket, "V switches directly to the unverified event ticket")
		check(text.contains(expected.appointment) and text.contains(expected.registrant) and text.contains(ticket) and text.contains(expected.event), "V shows all four ticket fields")
		check(contract.selected_ids == selected_before and contract.contract_info == expected and ticket == contract.ticket_number, "Opening documents never rerolls")
		await press_key(KEY_V)
		var npc := expansion.get_node("Receptionist")
		await aim(npc,Vector3(31.1,0,27))
		await press_e()
		await press_e()
		await press_e()
		check(ui.visible and ui.mode == "quiz" and not contract.has_ticket,"Conversation starts verification")
		var values := [expected.event, expected.registrant, ticket, expected.appointment]
		for q in 4:
			var question: Dictionary = ui.questions[q]
			var unique := {}
			for choice in question.answers:
				unique[choice] = true
			check(question.answers.size() == 4 and unique.size() == 4 and question.answers[question.correct] == values[q],"Four unique answers tied to event field %d"%(q+1))
			answer_positions[question.correct] = true
			await press_key(KEY_1 + int(question.correct))
		check(contract.has_ticket and ui.mode == "granted" and ui.dialogue.visible, "All four answers grant the pass")
		check(player.selected_tool == selected_tool, "Numbered quiz answers do not select an item")
		await press_e()
		await press_key(KEY_V)
		check(ui.message.text.contains("ĐÃ XÁC THỰC"), "The event ticket is stamped")
		check(ui.visible and ui.mode == "ticket" and ui.source == null and ui.question.text.contains(ticket) and ui.question.text.contains(expected.registrant), "V reopens the matching saved pass")
		check(root.get_visible_rect().encloses(ui.panel.get_global_rect()),"Ticket fits on screen")
		ui.close_panel()
		# End a real attempt; restart must use production random selection, not fixture.
		level.get_node("StealthDirector")._catch(level.get_node("Guard_G1"))
		await frames(4)
		check(await restart_real() and not contract.accepted and not contract.has_ticket
			and data.CONTRACTS.has(contract.contract_info),"Caught restart clears progress and draws a valid fresh contract")
	check(answer_positions.size() >= 2,"Answer positions vary rather than hard-coding a fixed button")
	print("Contract variants verification: %d checks, %d failures; draws %s"%[checks,failures,counts])
	silence()
	current_scene = null
	level.free()
	await process_frame
	quit(0 if failures == 0 else 1)
