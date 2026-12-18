# Museum UI Controller — Gerencia a interface 2D do museu
# Controla seleção de planetas, cards e painéis informativos
# Cena: museum_main.tscn

extends Control

# ---------- Dados dos missões (reutilizados dos dossiers existentes) ----------
# Estes dicionários contêm os textos já validados dos dossiers educacionais

const MISSIONS_LUA := {
	"apollo11": {
		"nome": "Apollo 11 — Base da Tranquilidade",
		"missao": "Primeira alunissagem tripulada da história (20/07/1969)",
		"importancia": "Neil Armstrong e Buzz Aldrin pisaram na Lua; 21,5 kg de amostras; EVA 2h31.",
		"importancia_str": "A humanidade pisou pela primeira vez em outro mundo.",
	},
	"apollo12": {
		"nome": "Apollo 12 — Oceanus Procellarum",
		"missao": "Segunda alunissagem precisa (19/11/1969)",
		"importancia": "Pete Conrad e Alan Bean; 34,4 kg de amostras; proximidade de Surveyor 3.",
		"importancia_str": "Demonstrou pouso de precisão para missões científicas seguintes.",
	},
	"surveyor3": {
		"nome": "Surveyor 3 — Sonda Visitada por Humanos",
		"missao": "Lander não tripulado (programa Surveyor), pousou 20/04/1967",
		"importancia": "Primeiro equipamento na Lua visitado por humanos; câmera e pá removidas pela Apollo 12.",
		"importancia_str": "Apenas equipamento na Lua visitado por humanos, com peças trazidas à Terra.",
	},
	"lrv_apollo15": {
		"nome": "LRV Apollo 15 — Primeiro Carro de Outro Mundo",
		"missao": "Veículo lunar elétrico (1971)",
		"importancia": "Multiplicou o alcance da exploração; 27,9 km em três traverses.",
		"importancia_str": "Permitiu ao tripulário alcançar zonas inatingíveis a pé.",
	},
	"alsep": {
		"nome": "Estação ALSEP — Ciência Ligada 24h por Ano",
		"missao": "Pacote de experimentos científicos (5 estações Apollo 12/14/15/16/17)",
		"importancia": "12.000 eventos sísmicos; campo magnético lunar; RTG SNAP-27 com Plutônio-238.",
		"importancia_str": "Estações desligadas em 30/09/1977 por corte de orçamento, não por falha.",
	},
}

const MISSIONS_MARTE := {
	"viking1": {
		"nome": "Viking 1 — Primeira Voz de Marte",
		"missao": "Primeiro pouso bem-sucedido em Marte (20/07/1976)",
		"importancia": "3 experimentos de biologia + GC-MS; céu cor-de-rosa; 4.500 imagens transmitidas.",
		"importancia_str": "Primeira voz humana enviada do solo marciano; debate sobre vida ainda aberto.",
	},
	"viking2": {
		"nome": "Viking 2 — Inverno de Utopia",
		"missao": "Pouso em Utopia Planitia (03/09/1976)",
		"importancia": "Geada de água fotografada (1979); primeiro reconhecimento visual de água congelada no solo marciano.",
		"importancia_str": "Primeira confirmação visual de água congelada no chão de Marte.",
	},
	"spirit": {
		"nome": "Spirit — O Sobrevivente de Gusev",
		"missao": "Rover Mars Exploration Rover A (2004)",
		"importancia": "Andou 7,73 km em mais de 2.200 dias; encontrou sílica e carbonatos (fontes termais antigas).",
		"importancia_str": "Mesmo preso, continuou medindo o balanço do planeta com precisão única.",
	},
	"opportunity": {
		"nome": "Opportunity — O Maratonista de Marte",
		"missao": "Rover Mars Exploration Rover B (2004)",
		"importancia": "Andou 45,16 km (recorde fora da Terra durante anos); blueberries de hematóita; jarosita; gipsita.",
		"importancia_str": "Completou maratona espacial (42,195 km) em 2015; missão encerrada em 2018 por tempestade global de poeira.",
	},
	"phoenix": {
		"nome": "Phoenix — A Água Sob o Gelo",
		"missao": "Lander de superfície (programa Scout, 2008)",
		"importancia": "Rasgou o solo e revelou gelo de água branco; detectou carbonato de cálcio e percloratos; observou neve caindo.",
		"importancia_str": "Prova direta de água congelada no solo; primeira neve observada caindo em Marte.",
	},
	"insight": {
		"nome": "InSight — O Ouvido do Interior de Marte",
		"missao": "Lander geofísico (2018)",
		"importancia": "Mais de 1.300 marsquakes; núcleo líquido raio ~1.830 km; sonda HP3 'toupeira' abandonada.",
		"importancia_str": "Mais de mil tremores revelaram espessura da crosta, manto maior que o esperado, núcleo líquido.",
	},
	"ingenuity": {
		"nome": "Ingenuity — Primeiro Voo em Outro Mundo",
		"missao": "Helicóptero experimental (2021)",
		"importancia": "1,8 kg; 72 voos; 17 km percorridos; 128 minutos de voo; lâminas de rotor danificadas no voo 72.",
		"importancia_str": "Primeiro avião de outro mundo; após 72 voos, lâminas quebradas encerram a missão.",
	},
}

# ---------- Nós da interface ----------
@onready var btn_lua: Button = $selection_container/planet_selector/btn_lua
@onready var btn_marte: Button = $selection_container/planet_selector/btn_marte
@onready var info_panel: Panel = $info_panel
@onready var footer_btn: Button = $footer_container/btn_fechar

# ---------- Estado ----------
var planeta_selecionado := ""
var painel_visivel := false

func _ready() -> void:
	# Conectar botões de planeta
	btn_lua.pressed.connect(_on_btn_lua_pressed)
	btn_marte.pressed.connect(_on_btn_marte_pressed)
	
	# Conectar botão de fechar
	footer_btn.pressed.connect(_on_fechar_pressed)
	
# Estado inicial
	info_panel.visible = false

func _on_btn_lua_pressed() -> void:
	planeta_selecionado = "lua"
	_mostrar_missoes(MISSOES_LUA)
	
func _on_btn_marte_pressed() -> void:
	planeta_selecionado = "marte"
	_mostrar_missoes(MISSIONS_MARTE)
	
func _mostrar_missoes(dicionario_missoes: Dictionary) -> void:
	# Esconder painel anterior se estivesse visível
	if painel_visivel:
		info_panel.visible = false
		painel_visivel = false
	
	info_panel.visible = true
	painel_visivel = true
	
	# Limpar cards anteriores
	for child in info_panel.get_children():
		child.queue_free()
	
	# Grid de cards
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_END
	grid.size_flags_vertical = Control.SIZE_SHRINK_END
	grid.separation = 16
	
	# Adicionar cards
	var idx := 0
	for id_missao, dados in dicionario_missoes:
		var card := _criar_card(id_missao, dados)
		grid.add_child(card)
		idx += 1
	
	info_panel.add_child(grid)
	info_panel.size = Vector2(info_panel.size.x, 400 + idx * 130)
	
	footer_btn.text = "Voltar ao Seleção"
	
	print("Painel aberto — " + str(idx) + " cards para " + planeta_selecionado)

func _criar_card(id_missao: String, dados: Dictionary) -> Control:
	var card := Control.new()
	card.name = "card_" + id_missao
	card.size = Vector2(260, 110)
	card.border_width = 1
	card.border_color = Color(0.2, 0.6, 0.9)
	
	var vbox := VBoxContainer.new()
	vbox.anchor_left_enabled = true
	vbox.anchor_right_enabled = true
	vbox.anchor_top_enabled = true
	vbox.anchor_bottom_enabled = true
	vbox.spacing = 2
	
	var lbl_nome := Label.new()
	lbl_nome.anchor_left_enabled = true
	lbl_nome.anchor_right_enabled = true
	lbl_nome.anchor_top_enabled = true
	lbl_nome.anchor_bottom_enabled = false
	lbl_nome.h_alignment = ALIGNMENT_CENTER
	lbl_nome.valign = VALUE_TOP
	lbl_nome.font_size = 13
	lbl_nome.text = dados["nome"]
	
	var lbl_desc := Label.new()
	lbl_desc.anchor_left_enabled = true
	lbl_desc.anchor_right_enabled = true
	lbl_desc.anchor_top_enabled = true
	lbl_desc.anchor_bottom_enabled = true
	lbl_desc.word_wrap = true
	lbl_desc.font_size = 10
	lbl_desc.text = dados["importancia_str"]
	
	vbox.add_child(lbl_nome)
	vbox.add_child(lbl_desc)
	card.add_child(vbox)
	
	# Efeito de hover
	card.mouse_entered.connect(func() card.add_theme_color_override("font_color", Color(0.3, 0.5, 0.8)))
	card.mouse_exited.connect(func() card.remove_theme_color_override("font_color"))
	
	return card

func _on_fechar_pressed() -> void:
	if planeta_selecionado == "":
		# Fechar o museu inteiro - notificar callback
		if trocar_cena_callback != null:
			trocar_cena_callback.finish()
		else:
			get_tree().root.queue_free()
	else:
		# Retornar à seleção de planetas
		info_panel.visible = false
		painel_visivel = false
		planeta_selecionado = ""
		footer_btn.text = "Iniciar exploração"
	print("Retornando à seleção ou fechando museu")

# Exportar callback para o controle de cena
export (callable) trocar_cena_callback