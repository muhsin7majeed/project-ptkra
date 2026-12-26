extends RefCounted

# Who rides, what they say, and the regulars' stories. Kept as plain words so
# they are easy to change.

# mood: what matters to this passenger. Lines are picked at random.
const MOODS := {
	"easy": {"share": 0.4, "start": ["Good day. No hurry at all.", "Nice car. Is it new?", "Take whichever road you like.", "The breeze is lovely today."], "good": ["Thank you, that was pleasant.", "Very smooth. Keep the change."], "bad": ["Hm. A little rough, that.", "Drive more gently next time."]},
	"hurry": {"share": 0.22, "start": ["Quickly, please. I am late!", "My bus leaves soon. Can you make it?", "The bank closes in a few minutes!"], "good": ["Right on time. You saved me!", "Fast and safe. Wonderful."], "bad": ["I have missed it now.", "Too late. Never mind."]},
	"careful": {"share": 0.2, "start": ["I have eggs with me. Slowly over the holes, please.", "My mother is not well. A gentle ride, please.", "There is a cake on my lap. No sudden braking!"], "good": ["Not one broken. Bless you.", "So gentle. Thank you."], "bad": ["Oh no. Look at this mess.", "I asked you to go slowly."]},
	"visitor": {"share": 0.18, "start": ["First time in Kerala! Everything is so green.", "Can we go slowly? I want to look at the water.", "Is that the sea over there?"], "good": ["What a beautiful drive.", "I will tell all my friends about you."], "bad": ["I hardly saw anything.", "That was a bit frightening."]},
}
# A faster ride than this many metres a second earns the hurried one's thanks.
const HURRY_PACE := 9.0
const GENTLE_SPEED := 17.0 # 61 km/h

# Regulars call once they have your number. Stops are indexes into career_stops.
# Each ride is one step of the story: what they say at the start and at the end.
const REGULARS: Array[Dictionary] = [
	{"id": "leela", "name": "Leela", "about": "Sells fish at Karuvatta", "after": 3, "from": 0, "to": 8, "mood": "careful", "story": [
		["The boats were late, so I need a car today. Can you carry a basket?", "You drive well. Give me your number, I will call you."],
		["My son says I should buy a scooter. At my age!", "The same time next week, then."],
		["He has found work in Kochi, my boy. The house is very quiet.", "Your uncle used to carry my baskets too. He never once took money at Onam."],
		["Look at this! He sent me a phone with a camera. Smile!", "I told the whole market about you. Drive safely, child."]]},
	{"id": "arjun", "name": "Arjun", "about": "Student, always late", "after": 6, "from": 9, "to": 6, "mood": "hurry", "story": [
		["Exam at ten. It is nearly ten. Please!", "I owe you my degree. I will call you again, probably late again."],
		["I was up all night with physics. Ask me anything. No, don’t.", "Made it! Two more exams."],
		["Last one today. If I pass, I leave for Bengaluru.", "Whatever happens, thank you."],
		["I passed! I am going to fix engines for a living. Real ones!", "When your uncle’s old car needs work, you call me. I mean it."]]},
	{"id": "ammachi", "name": "Mariamma", "about": "Church on Sundays, and most other days", "after": 10, "from": 5, "to": 12, "mood": "careful", "story": [
		["Slowly, child. God is not in a hurry and neither am I.", "Such a polite driver. I will tell Father about you."],
		["In my day we came here by boat. No road at all.", "Eat something. You are too thin."],
		["Raghavan was your uncle? He drove me to my own wedding!", "In a red car. Oh, how it shone."],
		["I found the photograph. There he is, and there is the car.", "Keep it. It belongs at the stand."]]},
	{"id": "nurse", "name": "Sister Reena", "about": "Night nurse at the health centre", "after": 15, "from": 11, "to": 14, "mood": "easy", "night": true, "story": [
		["Night shift. You are the only car on the road.", "It is good to know somebody is awake. May I keep your number?"],
		["Three babies last night. All loud, all healthy.", "I sleep now. The world can wait."],
		["We lost someone tonight. Can you just drive for a while?", "Thank you for not saying anything."],
		["They have made me head nurse! I bought sweets for everyone. Take two.", "If you ever need the health centre, ask for me."]]},
	{"id": "coach", "name": "Shaji", "about": "Coaches the village football team", "after": 20, "from": 2, "to": 13, "mood": "easy", "story": [
		["Eleven boys, one ball, no goalposts. We manage.", "Come and watch some evening."],
		["We lost seven to nil. But the seventh was a very good goal.", "They are improving. I think."],
		["A sponsor would help. Even a small one. A taxi stand, for example.", "Think about it!"],
		["We won! WON! Drive round the ground once, sound the horn!", "Your stand’s name goes on the shirts, whenever it opens."]]},
	{"id": "raghavan", "name": "Raghavan", "about": "Your uncle", "after": 28, "from": 4, "to": 1, "mood": "careful", "story": [
		["So. You really did come home. Drive, let me see how you handle her.", "Not bad. You brake like your father."],
		["They closed my stand when the bridge road was cut. Everyone went to the highway.", "PTKRA Taxi. Eleven cars we had, once."],
		["The old Kiri is still in the shed. She hasn’t run in three years.", "I could never sell her."],
		["Leela, Mariamma, the football boys. They all told me about you.", "Get yourself a second car and a good name. Then we will talk about the stand."]]},
]


static func pick_mood(rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	for mood: String in MOODS:
		roll -= MOODS[mood].share
		if roll <= 0.0:
			return mood
	return "easy"


static func regular(id: String) -> Dictionary:
	for person in REGULARS:
		if person.id == id:
			return person
	return {}
