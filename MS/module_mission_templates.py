(ti_before_mission_start, 0, 0, [], [
    (call_script, "script_acwr_lip_reset"),
    (call_script, "script_acwr_lip_bank"),
]),
(0, 0, 0, [
    (this_or_next|team_slot_ge, 0, slot_team_lip_actor, 1),
    (this_or_next|team_slot_ge, 1, slot_team_lip_actor, 1),
    (team_slot_ge, 2, slot_team_lip_actor, 1),
], [(call_script, "script_acwr_lip_faces")]),
