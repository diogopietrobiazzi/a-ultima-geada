extends Node

const MAX_HAND_SIZE = 30

const CARD_FAZENDA = preload("res://Data/fazenda.tres")
const CARD_TENDA = preload("res://Data/tenda.tres")
const CARD_LENHADOR = preload("res://Data/lenhador.tres")
const CARD_MINA = preload("res://Data/mina.tres")
const CARD_COLHEITA = preload("res://Data/colheita_divina.tres")
const CARD_CHAMA = preload("res://Data/chama_eterna.tres")
const CARD_ESPERANCA = preload("res://Data/aura_esperanca.tres")
const CARD_EXPLORACAO = preload("res://Data/exploracao.tres")

@export var starting_deck: Array[CardData] = []

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var hand: Array[CardData] = []
var all_cards: Array[CardData] = []

signal hand_updated(hand_cards: Array)

func _ready() -> void:
	_load_default_cards()
	reset()

func _load_default_cards() -> void:
	all_cards = [
		CARD_FAZENDA,
		CARD_TENDA,
		CARD_LENHADOR,
		CARD_MINA,
		CARD_COLHEITA,
		CARD_CHAMA,
		CARD_ESPERANCA,
		CARD_EXPLORACAO,
	]

	if starting_deck.is_empty():
		starting_deck = [
			CARD_FAZENDA,
			CARD_TENDA,
			CARD_LENHADOR,
			CARD_MINA,
			CARD_COLHEITA,
			CARD_EXPLORACAO,
		]

func reset() -> void:
	_load_default_cards()
	draw_pile.clear()
	discard_pile.clear()
	hand.clear()
	initialize_deck()
	draw_initial_hand()

func initialize_deck() -> void:
	draw_pile = starting_deck.duplicate()
	draw_pile.shuffle()

func draw_initial_hand() -> void:
	for i in range(3):
		_draw_card_without_emit()
	hand_updated.emit(hand)

func draw_card() -> void:
	if _draw_card_without_emit():
		hand_updated.emit(hand)

func _draw_card_without_emit() -> bool:
	if hand.size() >= MAX_HAND_SIZE:
		return false

	if draw_pile.is_empty() and not _recycle_discard_pile():
		return false

	hand.append(draw_pile.pop_back())
	return true

func _recycle_discard_pile() -> bool:
	if discard_pile.is_empty():
		return false

	draw_pile = discard_pile.duplicate()
	draw_pile.shuffle()
	discard_pile.clear()
	return true

func get_random_cards(amount: int) -> Array[CardData]:
	var result: Array[CardData] = []
	var pool = all_cards.duplicate()
	for i in range(amount):
		if pool.is_empty():
			pool = all_cards.duplicate()

		var index = randi() % pool.size()
		result.append(pool[index])
		pool.remove_at(index)
	return result

func add_card_to_deck(card: CardData) -> void:
	if hand.size() < MAX_HAND_SIZE:
		hand.append(card)
		hand_updated.emit(hand)
	else:
		discard_pile.append(card)

func play_card(card: CardData) -> void:
	if card in hand:
		hand.erase(card)
		discard_pile.append(card)
		hand_updated.emit(hand)

func sell_card(card: CardData) -> void:
	if card in hand:
		if card.cost_gold > 0:
			ResourceManager.add_gold(maxi(1, int(card.cost_gold / 2.0)))
		if card.cost_wood > 0:
			ResourceManager.add_wood(maxi(1, int(card.cost_wood / 2.0)))
		if card.cost_food > 0:
			ResourceManager.add_food(maxi(1, int(card.cost_food / 2.0)))
			
		hand.erase(card)
		hand_updated.emit(hand)

func discard_entire_hand() -> void:
	for card in hand:
		discard_pile.append(card)
	hand.clear()
	hand_updated.emit(hand)
