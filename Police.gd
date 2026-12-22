class_name Police
extends RefCounted

## De politie. Voorlopig alleen een uiterlijk: Figure tekent iemand als agent bij show_member()
## met het type Police.TYPE. De politie staat bewust niet in GangType.INFO, want alles wat daar
## staat, kun je als speler kiezen of als tegenstander krijgen.
##
## De rangen hebben dezelfde nummers als die van GangMember. Een Don is er niet.

const TYPE := "police"
const COLOR := Color("2f7de0")

enum Rank { OFFICER = 1, INSPECTOR, RIOT, SWAT }
const RANK_NAMES := {
	Rank.OFFICER: "Officer", Rank.INSPECTOR: "Inspector", Rank.RIOT: "Riot police", Rank.SWAT: "SWAT",
}
