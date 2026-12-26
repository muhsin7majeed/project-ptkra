extends RefCounted

# Loan terms. The rate depends on the credit score and the deposit, not on the
# size of the loan: a larger one already costs more in total.
const START_SCORE := 600
const LOW_SCORE := 400
const TOP_SCORE := 850
const LATE_FEE := 0.1 # Share of the missed payment.
const TERMS: Array[Dictionary] = [
	{"name": "Short", "days": 60, "rate": 0.05},
	{"name": "Medium", "days": 100, "rate": 0.08},
	{"name": "Long", "days": 150, "rate": 0.13},
]
const LEAST_DEPOSIT := 0.05


# The most the bank will lend in all.
static func limit(score: int) -> int:
	return clampi(500000 + (score - START_SCORE) * 7500, 0, 2400000)


static func available(profile: RefCounted) -> int:
	return maxi(0, limit(profile.score) - profile.owes())


static func least_deposit(price: int) -> int:
	return ceili(price * LEAST_DEPOSIT / 1000.0) * 1000


static func offers(price: int, deposit: int, score: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var amount := maxi(0, price - deposit)
	for term in TERMS:
		var rate: float = clampf(term.rate + (700 - score) * 0.0003 - (float(deposit) / price - LEAST_DEPOSIT) * 0.12, 0.02, 0.25)
		var payment := ceili(amount * (1.0 + rate) / term.days / 10.0) * 10
		result.append({"name": term.name, "days": term.days, "rate": rate, "amount": amount, "payment": payment, "total": payment * term.days})
	return result


# Why a car can't be bought right now, or an empty string.
static func refusal(profile: RefCounted, price: int, deposit: int) -> String:
	if deposit < least_deposit(price):
		return "The bank asks for at least %d%% up front." % roundi(LEAST_DEPOSIT * 100.0)
	if deposit > profile.balance:
		return "You don't have that much money."
	if price - deposit > available(profile):
		return "The bank will lend you up to %s for now. Pay on time and earn good ratings to raise it."
	return ""


static func words(score: int) -> String:
	for step: Array in [[780, "Excellent"], [720, "Very good"], [660, "Good"], [600, "Fair"], [520, "Weak"]]:
		if score >= step[0]:
			return step[1]
	return "Poor"
