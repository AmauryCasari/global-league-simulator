-- =====================================================================
-- GLOBAL LEAGUE SIMULATOR - Banco de dados (MySQL / MariaDB)
-- Trabalho de Graduacao - Analise e Desenvolvimento de Sistemas
-- =====================================================================
-- COMO USAR:
--   1) Abra o phpMyAdmin (XAMPP) -> aba "Importar" -> escolha este arquivo
--   2) Ou, pelo terminal:  mysql -u root -p < database.sql
-- Este arquivo APAGA e RECRIA o banco. Nao rode em producao com dados reais.
-- =====================================================================

DROP DATABASE IF EXISTS global_league_simulator;
CREATE DATABASE global_league_simulator
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;
USE global_league_simulator;

-- ---------------------------------------------------------------------
-- TABELA: usuario  (sem FK)
-- Guarda quem joga. A senha NUNCA e salva em texto puro: o PHP grava o
-- hash gerado por password_hash() -- por isso o campo tem 255 caracteres.
-- ---------------------------------------------------------------------
CREATE TABLE usuario (
    id_usuario     INT           NOT NULL AUTO_INCREMENT,
    nome_usuario   VARCHAR(50)   NOT NULL,
    email          VARCHAR(100)  NOT NULL,
    senha          VARCHAR(255)  NOT NULL,
    foto_perfil    VARCHAR(255)  NOT NULL DEFAULT 'avatar.webp',
    saldo_moedas   INT           NOT NULL DEFAULT 100,
    data_cadastro  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_usuario),
    -- e-mail unico atende a pre-condicao do RF1 ("nao pode existir cadastro
    -- anterior com o mesmo e-mail") mesmo se dois cadastros chegarem juntos
    UNIQUE KEY uk_usuario_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: ligas  (sem FK)
-- Filtro de liga da escolha de times do Modo Mundo (Brasileirao, LaLiga...).
-- "imagem" e o nome de um arquivo da pasta img/ (NULL = icone de mundo, usado
-- pelas Selecoes). A ordem manda na posicao do botao no filtro.
-- ---------------------------------------------------------------------
CREATE TABLE ligas (
    id_liga     INT           NOT NULL AUTO_INCREMENT,
    nome_liga   VARCHAR(50)   NOT NULL,
    imagem      VARCHAR(255)  NULL,
    ordem       INT           NOT NULL DEFAULT 0,
    PRIMARY KEY (id_liga),
    UNIQUE KEY uk_ligas_nome (nome_liga)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO ligas (id_liga, nome_liga, imagem, ordem) VALUES
(1, 'Brasileirão',    'liga_brasileirao.webp', 1),
(2, 'Premier League', 'liga_premier.webp',     2),
(3, 'LaLiga',         'liga_laliga.webp',      3),
(4, 'Serie A',        'liga_serie_a.webp',     4),
(5, 'Seleções',       'liga_selecoes.webp',    7),
(6, 'Ligue 1',        'liga_ligue1.webp',      5),
(7, 'Bundesliga',     'liga_bundesliga.webp',  6);

-- ---------------------------------------------------------------------
-- TABELA: times_reais  (FK -> ligas)
-- Times do "Modo Mundo". nivel_forca e a media da forca dos jogadores e
-- e calculado automaticamente no final deste arquivo.
-- ---------------------------------------------------------------------
CREATE TABLE times_reais (
    id_time_real  INT           NOT NULL AUTO_INCREMENT,
    nome_time     VARCHAR(100)  NOT NULL,
    escudo        VARCHAR(255)  NOT NULL,
    pais_origem   VARCHAR(50)   NOT NULL,
    -- 'Clube' ou 'Selecao'. So os clubes entram nos pacotes da loja; as
    -- selecoes existem apenas no Modo Mundo (ver os pacotes mais abaixo).
    tipo          ENUM('Clube','Selecao') NOT NULL DEFAULT 'Clube',
    nivel_forca   INT           NOT NULL DEFAULT 0,
    -- Esquema tatico que melhor encaixa no elenco (ver melhorEsquemaDoElenco()
    -- em php/includes/funcoes.php). E o esquema que o time ja vem usando.
    esquema_padrao VARCHAR(10)  NOT NULL DEFAULT '4-3-3',
    -- Cor da camisa do time (hexadecimal), igual a cor_principal de time_usuario.
    -- Pinta as bolinhas dos jogadores nos campos e cartoes do Modo Mundo.
    cor_principal VARCHAR(7)    NOT NULL DEFAULT '#C9962F',
    -- O "Base Global" (elenco que todo usuario ganha ao se cadastrar) fica
    -- com 0 aqui, para nao aparecer na lista de times do Modo Mundo.
    disponivel_mundo TINYINT(1) NOT NULL DEFAULT 1,
    -- Liga do time no filtro da escolha de times (NULL = aparece em "Outros clubes").
    id_liga       INT           NULL,
    PRIMARY KEY (id_time_real),
    KEY idx_times_liga (id_liga),
    CONSTRAINT fk_times_liga FOREIGN KEY (id_liga)
        REFERENCES ligas (id_liga) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: jogadores  (FK -> times_reais)
-- ---------------------------------------------------------------------
CREATE TABLE jogadores (
    id_jogador    INT           NOT NULL AUTO_INCREMENT,
    id_time_real  INT           NOT NULL,
    nome          VARCHAR(100)  NOT NULL,
    posicao       VARCHAR(30)   NOT NULL,
    raridade      VARCHAR(20)   NOT NULL DEFAULT 'Comum',
    forca_geral   INT           NOT NULL,
    PRIMARY KEY (id_jogador),
    KEY idx_jogadores_time (id_time_real),
    CONSTRAINT fk_jogadores_time FOREIGN KEY (id_time_real)
        REFERENCES times_reais (id_time_real) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: jogador_posicoes_secundarias  (FK -> jogadores)
-- Alem da posicao natural (coluna "posicao" de jogadores), um jogador
-- pode ter ate 3 posicoes secundarias, onde ele rende o over TOTAL --
-- sem o desconto de quem esta fora de posicao (ver forcaNaPosicao() em
-- php/includes/funcoes.php). E opcional: a maioria dos jogadores nao
-- tem nenhuma linha aqui.
-- O limite de 3 nao e imposto pelo banco, so por quem cadastra os dados
-- diretamente neste arquivo -- nao ha tela para o usuario editar isso.
-- ---------------------------------------------------------------------
CREATE TABLE jogador_posicoes_secundarias (
    id_jogador  INT          NOT NULL,
    posicao     VARCHAR(30)  NOT NULL,
    PRIMARY KEY (id_jogador, posicao),
    CONSTRAINT fk_pos_secundaria_jogador FOREIGN KEY (id_jogador)
        REFERENCES jogadores (id_jogador) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: colecao_usuario  (FK -> usuario, jogadores)
-- Cartas que o usuario ganhou abrindo pacotes.
-- A chave unica (usuario + jogador) permite usar ON DUPLICATE KEY UPDATE
-- para somar copias em vez de criar linhas repetidas.
-- ---------------------------------------------------------------------
CREATE TABLE colecao_usuario (
    id_colecao         INT NOT NULL AUTO_INCREMENT,
    id_usuario         INT NOT NULL,
    id_jogador         INT NOT NULL,
    quantidade_copias  INT NOT NULL DEFAULT 1,
    PRIMARY KEY (id_colecao),
    UNIQUE KEY uk_colecao_usuario_jogador (id_usuario, id_jogador),
    CONSTRAINT fk_colecao_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON DELETE CASCADE,
    CONSTRAINT fk_colecao_jogador FOREIGN KEY (id_jogador)
        REFERENCES jogadores (id_jogador) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: pacotes_loja  (sem FK)
-- ---------------------------------------------------------------------
CREATE TABLE pacotes_loja (
    id_pacote             INT          NOT NULL AUTO_INCREMENT,
    nome_pacote           VARCHAR(50)  NOT NULL,
    custo_moedas          INT          NOT NULL,
    raridade_contida      VARCHAR(30)  NOT NULL,
    quantidade_jogadores  INT          NOT NULL,
    PRIMARY KEY (id_pacote)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: pacotes_jogadores  (intermediaria: pacotes_loja <-> jogadores)
-- Define quais cartas podem sair de cada pacote.
-- ---------------------------------------------------------------------
CREATE TABLE pacotes_jogadores (
    id_pacote_jogador INT NOT NULL AUTO_INCREMENT,
    id_pacote         INT NOT NULL,
    id_jogador        INT NOT NULL,
    PRIMARY KEY (id_pacote_jogador),
    UNIQUE KEY uk_pacote_jogador (id_pacote, id_jogador),
    CONSTRAINT fk_pj_pacote FOREIGN KEY (id_pacote)
        REFERENCES pacotes_loja (id_pacote) ON DELETE CASCADE,
    CONSTRAINT fk_pj_jogador FOREIGN KEY (id_jogador)
        REFERENCES jogadores (id_jogador) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: simulacoes_partidas  (FK -> usuario)
-- Historico de partidas (RF4). Eventos e estatisticas sao guardados como
-- texto em formato JSON, para nao precisar de mais tabelas.
-- ---------------------------------------------------------------------
CREATE TABLE simulacoes_partidas (
    id_partida         INT           NOT NULL AUTO_INCREMENT,
    id_usuario         INT           NOT NULL,
    modo_jogo          VARCHAR(20)   NOT NULL,
    tipo_partida       VARCHAR(20)   NOT NULL,
    time_mandante      VARCHAR(100)  NOT NULL,
    escudo_mandante    VARCHAR(255)  NOT NULL DEFAULT '',
    time_visitante     VARCHAR(100)  NOT NULL,
    escudo_visitante   VARCHAR(255)  NOT NULL DEFAULT '',
    placar_mandante    INT           NOT NULL,
    placar_visitante   INT           NOT NULL,
    eventos_partida    TEXT          NOT NULL,
    estatisticas       TEXT          NOT NULL,
    moedas_ganhas      INT           NOT NULL DEFAULT 0,
    data_hora          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_partida),
    KEY idx_partidas_usuario (id_usuario, data_hora),
    CONSTRAINT fk_partidas_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: time_usuario  (FK -> usuario)
-- Identidade do clube criado pelo jogador no modo "Meu Time" (RF13).
-- ---------------------------------------------------------------------
CREATE TABLE time_usuario (
    id_time_usuario INT           NOT NULL AUTO_INCREMENT,
    id_usuario      INT           NOT NULL,
    nome_time       VARCHAR(100)  NOT NULL,
    escudo          VARCHAR(255)  NOT NULL DEFAULT 'escudo_padrao.webp',
    cor_principal   VARCHAR(7)    NOT NULL DEFAULT '#C9962F',
    nivel_forca     INT           NOT NULL DEFAULT 0,
    PRIMARY KEY (id_time_usuario),
    UNIQUE KEY uk_time_usuario (id_usuario),
    CONSTRAINT fk_time_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: escalacoes  (FK -> usuario)
-- Tatica salva. Cada usuario tem uma escalacao por modo de jogo.
-- ---------------------------------------------------------------------
CREATE TABLE escalacoes (
    id_escalacao   INT          NOT NULL AUTO_INCREMENT,
    id_usuario     INT          NOT NULL,
    esquema_tatico VARCHAR(10)  NOT NULL,
    estilo_jogo    VARCHAR(30)  NOT NULL,
    modo_jogo      VARCHAR(20)  NOT NULL,
    PRIMARY KEY (id_escalacao),
    UNIQUE KEY uk_escalacao_usuario_modo (id_usuario, modo_jogo),
    CONSTRAINT fk_escalacoes_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: titulares_escalacao  (intermediaria: escalacoes <-> jogadores)
-- Os 11 titulares escolhidos.
-- ---------------------------------------------------------------------
CREATE TABLE titulares_escalacao (
    id_titular   INT NOT NULL AUTO_INCREMENT,
    id_escalacao INT NOT NULL,
    id_jogador   INT NOT NULL,
    PRIMARY KEY (id_titular),
    KEY idx_titulares_escalacao (id_escalacao),
    CONSTRAINT fk_tit_escalacao FOREIGN KEY (id_escalacao)
        REFERENCES escalacoes (id_escalacao) ON DELETE CASCADE,
    CONSTRAINT fk_tit_jogador FOREIGN KEY (id_jogador)
        REFERENCES jogadores (id_jogador) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================================
-- POPULACAO DOS DADOS - MODO MUNDO
-- =====================================================================

INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem) VALUES
(1, 'Corinthians', 'https://upload.wikimedia.org/wikipedia/pt/b/b4/Corinthians_simbolo.png', 'Brasil'),
(2, 'Milan',       'https://www.ogol.com.br/img/logos/equipas_a_data/5356_logo__20260720120416.png', 'Itália'),
(3, 'São Paulo',   'https://upload.wikimedia.org/wikipedia/commons/4/4b/S%C3%A3o_Paulo_Futebol_Clube.png?utm_source=pt.wikipedia.org&utm_campaign=index&utm_content=original', 'Brasil'),
(4, 'Barcelona',   'https://assets.football-logos.cc/logos/spain/1500x1500/barcelona.8e8b43a3.png', 'Espanha');

-- ---- Corinthians (Brasil) -------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(1, 'Hugo Souza',        'GOL', 79),
(1, 'Matheuzinho',       'LD',  75),
(1, 'Gabriel Paulista',  'ZAG', 73),
(1, 'Gustavo Henrique',  'ZAG', 72),
(1, 'Matheus Bidu',      'LE',  76),
(1, 'Raniele',           'VOL', 75),
(1, 'Allan',             'VOL', 73),
(1, 'Rodrigo Garro',     'MAT', 80),
(1, 'Breno Bidon',       'MC',  77),
(1, 'Matheus Pereira',   'MAT', 73),
(1, 'André Carrillo',    'MC',  75),
(1, 'Vitinho',           'PE',  69),
(1, 'Memphis Depay',     'ATA', 80),
(1, 'Yuri Alberto',      'ATA', 80),
(1, 'Pedro Raul',        'ATA', 73),
(1, 'Matheus Donelli',   'GOL', 69);

-- ---- Milan (Itália) --------------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(2, 'Mike Maignan',      'GOL', 87),
(2, 'A. Saelemaekers',   'LD',  78),
(2, 'Fikayo Tomori',     'ZAG', 79),
(2, 'Matteo Gabbia',     'ZAG', 78),
(2, 'Pervis Estupiñán',  'LE',  77),
(2, 'Youssouf Fofana',   'VOL', 79),
(2, 'Ismaël Bennacer',   'VOL', 78),
(2, 'Adrien Rabiot',     'MC',  84),
(2, 'R. Loftus-Cheek',   'MC',  78),
(2, 'Christian Pulisic', 'PD',  84),
(2, 'Samuel Chukwueze',  'PD',  77),
(2, 'Rafael Leão',       'PE',  83),
(2, 'C. Nkunku',         'ATA', 79),
(2, 'Gonçalo Ramos',     'ATA', 78),
(2, 'Santiago Giménez',  'ATA', 77),
(2, 'P. Terracciano',    'GOL', 76);

-- ---- São Paulo (Brasil) ---------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(3, 'Rafael',            'GOL', 74),
(3, 'Wendell',           'LD',  75),
(3, 'Alan Franco',       'ZAG', 76),
(3, 'Rafael Toloi',      'ZAG', 73),
(3, 'Enzo Díaz',         'LE',  75),
(3, 'Danielzinho',       'VOL', 73),
(3, 'Marcos Antônio',    'MC',  77),
(3, 'Damián Bobadilla',  'MC',  75),
(3, 'Gonzalo Tapia',     'PD',  73),
(3, 'Calleri',           'ATA', 76),
(3, 'Ferreirinha',       'PE',  76),
(3, 'Carlos Coronel',    'GOL', 72),
(3, 'Cédric Soares',     'LD',  71),
(3, 'Robert Arboleda',   'ZAG', 74),
(3, 'Artur',             'PD',  73),
(3, 'Luciano',           'ATA', 75);

-- ---- Barcelona (Espanha) --------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(4, 'Joan García',         'GOL', 86),
(4, 'Jules Koundé',        'LD',  85),
(4, 'Pau Cubarsí',         'ZAG', 86),
(4, 'Eric García',         'ZAG', 85),
(4, 'Alejandro Balde',     'LE',  82),
(4, 'Frenkie de Jong',     'VOL', 86),
(4, 'Pedri',               'MC',  90),
(4, 'Dani Olmo',           'MC',  84),
(4, 'Lamine Yamal',        'PD',  90),
(4, 'Rodri',               'VOL', 90),
(4, 'Raphinha',            'PE',  88),
(4, 'Wojciech Szczęsny',   'GOL', 81),
(4, 'Andreas Christensen', 'ZAG', 79),
(4, 'João Cancelo',        'LD',  83),
(4, 'Fermín López',        'MC',  85),
(4, 'Anthony Gordon',      'PE',  82);

-- ---- Base Global: elenco inicial que todo usuario novo ganha ---------
-- Sao jogadores ficticios, de forca modesta (63 a 73), so para o jogador
-- conseguir montar um time e jogar assim que se cadastra, sem precisar
-- comprar pacotes antes.
--   * disponivel_mundo = 0  -> nao aparece na escolha de times do Modo Mundo
--   * pais_origem = 'Inicial' -> nao entra em nenhum pacote da loja
--     (os pacotes filtram por Brasil/Itália/Espanha, ou por forca alta)
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, disponivel_mundo) VALUES
(5, 'Base Global', 'escudo_padrao.webp', 'Inicial', 0);

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(5, 'Ubiratan Alves',    'GOL', 68),
(5, 'Nilso Barreto',     'GOL', 63),
(5, 'Cleiton Mafra',     'LD',  69),
(5, 'Jandir Sequeira',   'LE',  68),
(5, 'Décio Marangoni',   'ZAG', 70),
(5, 'Valter Pontes',     'ZAG', 68),
(5, 'Aristides Fão',     'ZAG', 65),
(5, 'Tarcísio Bueno',    'VOL', 73),
(5, 'Edmar Cavalli',     'VOL', 66),
(5, 'Higino Salvatti',   'MC',  73),
(5, 'Wandeco Prates',    'MC',  70),
(5, 'Osmar Trindade',    'MC',  66),
(5, 'Juvenal Braga',     'PD',  73),
(5, 'Sidnei Vasques',    'PE',  69),
(5, 'Rogério Manchini',  'ATA', 73),
(5, 'Bady Corrêa',       'ATA', 67);

-- ---- Santos (Brasil) -------------------------------------------------
-- Entra depois do Base Global (id 5) de proposito: assim os ids dos
-- jogadores acima nao mudam e as posicoes secundarias continuam certas.
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem) VALUES
(6, 'Santos', 'https://upload.wikimedia.org/wikipedia/commons/0/0e/Santos_Futebol_Clube_logo_%28with_stars_and_crown%29.png', 'Brasil');

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(6, 'Gabriel Brazão',    'GOL', 76),
(6, 'Diógenes',          'GOL', 71),
(6, 'Rodinei',           'LD',  76),
(6, 'Luan Peres',        'ZAG', 76),
(6, 'Lucas Veríssimo',   'ZAG', 78),
(6, 'Gustavo Henrique',  'ZAG', 74),
(6, 'Escobar',           'LE',  72),
(6, 'Gabriel Menino',    'VOL', 75),
(6, 'Arthur',            'MC',  76),
(6, 'João Schmidt',      'MC',  74),
(6, 'Gabriel Bontempo',  'MAT', 72),
(6, 'Rollheiser',        'PD',  75),
(6, 'Neymar',            'MAT', 82),
(6, 'Thaciano',          'ATA', 74),
(6, 'Everton Cebolinha', 'ATA', 78),
(6, 'Gabigol',           'ATA', 79);

-- ---- Brasil (Selecao, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(7, 'Brasil', 'https://upload.wikimedia.org/wikipedia/commons/9/99/Brazilian_Football_Confederation_logo.svg', 'Brasil', 'Selecao');

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(7, 'Alisson', 'GOL', 89),
(7, 'Ederson', 'GOL', 88),
(7, 'Danilo', 'LD', 79),
(7, 'Alex Sandro', 'LE', 77),
(7, 'Marquinhos', 'ZAG', 87),
(7, 'Gabriel Magalhães', 'ZAG', 86),
(7, 'Bremer', 'ZAG', 84),
(7, 'Casemiro', 'VOL', 83),
(7, 'Éderson', 'VOL', 82),
(7, 'Bruno Guimarães', 'MC', 85),
(7, 'Lucas Paquetá', 'MAT', 81),
(7, 'Vinícius Júnior', 'PE', 91),
(7, 'Neymar', 'MAT', 82),
(7, 'Gabriel Martinelli', 'PE', 84),
(7, 'Raphinha', 'PD', 88),
(7, 'Endrick', 'ATA', 83);

-- ---- França (Selecao, Copa do Mundo 2026) ----------------------------
-- Entra DEPOIS da Selecao Brasileira de proposito: assim os ids dos
-- jogadores acima nao mudam. Selecao so existe no Modo Mundo (nao entra
-- nos pacotes da loja).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(8, 'França', 'https://upload.wikimedia.org/wikipedia/en/1/12/France_national_football_team_seal.svg', 'França', 'Selecao');

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(8, 'Mike Maignan', 'GOL', 87),
(8, 'Brice Samba', 'GOL', 79),
(8, 'Jules Koundé', 'LD', 85),
(8, 'Theo Hernández', 'LE', 85),
(8, 'William Saliba', 'ZAG', 87),
(8, 'Ibrahima Konaté', 'ZAG', 85),
(8, 'Dayot Upamecano', 'ZAG', 87),
(8, 'Aurélien Tchouaméni', 'VOL', 86),
(8, 'N''Golo Kanté', 'VOL', 82),
(8, 'Adrien Rabiot', 'MC', 84),
(8, 'Warren Zaïre-Emery', 'MC', 83),
(8, 'Manu Koné', 'MC', 80),
(8, 'Michael Olise', 'MAT', 90),
(8, 'Ousmane Dembélé', 'PD', 90),
(8, 'Bradley Barcola', 'PE', 83),
(8, 'Kylian Mbappé', 'ATA', 94);

-- ---- Portugal (Selecao, Copa do Mundo 2026) --------------------------
-- Entra DEPOIS da França de proposito: assim os ids dos jogadores acima
-- nao mudam. Selecao so existe no Modo Mundo (nao entra nos pacotes).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(9, 'Portugal', 'https://upload.wikimedia.org/wikipedia/en/e/e4/Portugal_national_football_team_logo.svg', 'Portugal', 'Selecao');

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(9, 'Diogo Costa', 'GOL', 85),
(9, 'Rui Silva', 'GOL', 79),
(9, 'Rúben Dias', 'ZAG', 88),
(9, 'Gonçalo Inácio', 'ZAG', 82),
(9, 'Nuno Mendes', 'LE', 89),
(9, 'Diogo Dalot', 'LD', 82),
(9, 'João Cancelo', 'LD', 83),
(9, 'Bruno Fernandes', 'MAT', 87),
(9, 'Bernardo Silva', 'MC', 87),
(9, 'Vitinha', 'MC', 90),
(9, 'João Neves', 'VOL', 88),
(9, 'Rúben Neves', 'VOL', 82),
(9, 'Cristiano Ronaldo', 'ATA', 86),
(9, 'Rafael Leão', 'PE', 83),
(9, 'Gonçalo Ramos', 'ATA', 78),
(9, 'Francisco Conceição', 'PD', 80);

-- ---- Brasil 2002 (Selecao, pentacampea do mundo) ---------------------
-- Entra DEPOIS da Portugal de proposito: assim os ids dos jogadores acima
-- nao mudam. Selecao so existe no Modo Mundo (nao entra nos pacotes).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(10, 'Brasil 2002', 'https://upload.wikimedia.org/wikipedia/commons/9/99/Brazilian_Football_Confederation_logo.svg', 'Brasil', 'Selecao');

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(10, 'Marcos', 'GOL', 86),
(10, 'Dida', 'GOL', 80),
(10, 'Cafu', 'LD', 90),
(10, 'Roberto Carlos', 'LE', 90),
(10, 'Lúcio', 'ZAG', 86),
(10, 'Roque Júnior', 'ZAG', 82),
(10, 'Edmílson', 'ZAG', 83),
(10, 'Belletti', 'LD', 80),
(10, 'Gilberto Silva', 'VOL', 85),
(10, 'Kléberson', 'MC', 80),
(10, 'Ronaldinho Gaúcho', 'PE', 91),
(10, 'Kaká', 'MC', 80),
(10, 'Vampeta', 'VOL', 76),
(10, 'Ronaldo', 'ATA', 96),
(10, 'Rivaldo', 'MAT', 92),
(10, 'Denílson', 'PE', 79);

-- ---- Holanda (Selecao, Holanda) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(11, 'Holanda', 'https://upload.wikimedia.org/wikipedia/pt/a/a1/Netherlands_national_football_team_logo_2017.png', 'Holanda', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#F36C21' WHERE id_time_real = 11;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 11;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(11, 'Bart Verbruggen', 'GOL', 82),
(11, 'Mark Flekken', 'GOL', 77),
(11, 'Virgil van Dijk', 'ZAG', 88),
(11, 'Denzel Dumfries', 'LD', 83),
(11, 'Micky van de Ven', 'ZAG', 82),
(11, 'Jurriën Timber', 'ZAG', 84),
(11, 'Nathan Aké', 'ZAG', 81),
(11, 'Frenkie de Jong', 'MC', 86),
(11, 'Ryan Gravenberch', 'MC', 85),
(11, 'Tijjani Reijnders', 'MC', 84),
(11, 'Teun Koopmeiners', 'MC', 79),
(11, 'Cody Gakpo', 'PE', 82),
(11, 'Memphis Depay', 'ATA', 80),
(11, 'Donyell Malen', 'PD', 83),
(11, 'Crysencio Summerville', 'PE', 80),
(11, 'Brian Brobbey', 'ATA', 78);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 11 AND nome = 'Denzel Dumfries';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 11 AND nome = 'Micky van de Ven';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 11 AND nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 11 AND nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 11 AND nome = 'Nathan Aké';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 11 AND nome = 'Frenkie de Jong';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 11 AND nome = 'Ryan Gravenberch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 11 AND nome = 'Teun Koopmeiners';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 11 AND nome = 'Cody Gakpo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 11 AND nome = 'Memphis Depay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 11 AND nome = 'Donyell Malen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 11 AND nome = 'Crysencio Summerville';

-- ---- Arsenal (Clube, Inglaterra) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(12, 'Arsenal', 'https://thumb.wikimedia.org/wikipedia/pt/thumb/5/53/Arsenal_FC.svg/1280px-Arsenal_FC.svg.png', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#EF0107' WHERE id_time_real = 12;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 12;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(12, 'David Raya', 'GOL', 87),
(12, 'Kepa Arrizabalaga', 'GOL', 78),
(12, 'William Saliba', 'ZAG', 87),
(12, 'Ben White', 'LD', 83),
(12, 'Gabriel Magalhães', 'ZAG', 86),
(12, 'Jurriën Timber', 'LD', 84),
(12, 'Riccardo Calafiori', 'LE', 82),
(12, 'Martin Ødegaard', 'MC', 86),
(12, 'Eberechi Eze', 'MC', 84),
(12, 'Mikel Merino', 'MC', 83),
(12, 'Martín Zubimendi', 'VOL', 84),
(12, 'Bruno Guimarães', 'MC', 85),
(12, 'Declan Rice', 'VOL', 88),
(12, 'Bukayo Saka', 'PD', 87),
(12, 'Viktor Gyökeres', 'ATA', 85),
(12, 'Kai Havertz', 'ATA', 82);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 12 AND nome = 'Ben White';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 12 AND nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 12 AND nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 12 AND nome = 'Riccardo Calafiori';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 12 AND nome = 'Martin Ødegaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 12 AND nome = 'Eberechi Eze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 12 AND nome = 'Mikel Merino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 12 AND nome = 'Martín Zubimendi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 12 AND nome = 'Bruno Guimarães';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 12 AND nome = 'Declan Rice';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 12 AND nome = 'Kai Havertz';

-- ---- Flamengo (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(13, 'Flamengo', 'https://upload.wikimedia.org/wikipedia/commons/2/22/Logo_Flamengo_crest_1980-2018.png', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C52613' WHERE id_time_real = 13;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 13;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(13, 'Agustín Rossi', 'GOL', 80),
(13, 'Andrew', 'GOL', 75),
(13, 'Léo Ortiz', 'ZAG', 80),
(13, 'Léo Pereira', 'ZAG', 80),
(13, 'Danilo', 'LD', 79),
(13, 'Alex Sandro', 'LE', 77),
(13, 'Emerson Royal', 'LD', 76),
(13, 'Giorgian de Arrascaeta', 'MAT', 83),
(13, 'Lucas Paquetá', 'MAT', 81),
(13, 'Nicolás de la Cruz', 'MC', 80),
(13, 'Saúl Ñíguez', 'MC', 78),
(13, 'Erick Pulgar', 'VOL', 78),
(13, 'Pedro', 'ATA', 81),
(13, 'Samuel Lino', 'PE', 80),
(13, 'Luiz Araújo', 'PD', 77),
(13, 'Bruno Henrique', 'PE', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 13 AND nome = 'Léo Pereira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 13 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 13 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 13 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 13 AND nome = 'Alex Sandro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 13 AND nome = 'Alex Sandro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 13 AND nome = 'Emerson Royal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 13 AND nome = 'Giorgian de Arrascaeta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 13 AND nome = 'Giorgian de Arrascaeta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 13 AND nome = 'Lucas Paquetá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 13 AND nome = 'Lucas Paquetá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 13 AND nome = 'Lucas Paquetá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 13 AND nome = 'Nicolás de la Cruz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 13 AND nome = 'Saúl Ñíguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 13 AND nome = 'Erick Pulgar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 13 AND nome = 'Erick Pulgar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 13 AND nome = 'Samuel Lino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 13 AND nome = 'Samuel Lino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 13 AND nome = 'Luiz Araújo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 13 AND nome = 'Luiz Araújo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 13 AND nome = 'Bruno Henrique';

-- ---- Real Madrid (Clube, Espanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(14, 'Real Madrid', 'https://upload.wikimedia.org/wikipedia/pt/9/98/Real_Madrid.png', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#F2F2F2' WHERE id_time_real = 14;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 14;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(14, 'Thibaut Courtois', 'GOL', 90),
(14, 'Andriy Lunin', 'GOL', 80),
(14, 'Marc Cucurella', 'LE', 86),
(14, 'Éder Militão', 'ZAG', 84),
(14, 'Ibrahima Konaté', 'ZAG', 85),
(14, 'Trent Alexander-Arnold', 'LD', 84),
(14, 'Antonio Rüdiger', 'ZAG', 83),
(14, 'Jude Bellingham', 'MAT', 90),
(14, 'Federico Valverde', 'MC', 87),
(14, 'Bernardo Silva', 'MC', 87),
(14, 'Aurélien Tchouaméni', 'VOL', 86),
(14, 'Arda Güler', 'MAT', 83),
(14, 'Kylian Mbappé', 'ATA', 94),
(14, 'Vinícius Júnior', 'PE', 91),
(14, 'Rodrygo', 'PD', 84),
(14, 'Endrick', 'ATA', 83);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 14 AND nome = 'Marc Cucurella';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Éder Militão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 14 AND nome = 'Trent Alexander-Arnold';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 14 AND nome = 'Jude Bellingham';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 14 AND nome = 'Jude Bellingham';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 14 AND nome = 'Federico Valverde';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Federico Valverde';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 14 AND nome = 'Bernardo Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Bernardo Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 14 AND nome = 'Bernardo Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 14 AND nome = 'Aurélien Tchouaméni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 14 AND nome = 'Aurélien Tchouaméni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 14 AND nome = 'Arda Güler';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Arda Güler';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Kylian Mbappé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 14 AND nome = 'Kylian Mbappé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 14 AND nome = 'Vinícius Júnior';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Vinícius Júnior';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 14 AND nome = 'Rodrygo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 14 AND nome = 'Rodrygo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 14 AND nome = 'Rodrygo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 14 AND nome = 'Endrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 14 AND nome = 'Endrick';

-- ---- Paris Saint-Germain (Clube, França) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
-- Quem tambem joga em selecao (Dembele, Zaire-Emery, Vitinha, Joao Neves,
-- Nuno Mendes, Marquinhos) tem o mesmo perfil
-- de posicao do outro time.
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(15, 'PSG', 'https://upload.wikimedia.org/wikipedia/en/thumb/a/a7/Paris_Saint-Germain_F.C..svg/500px-Paris_Saint-Germain_F.C..svg.png', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#004170' WHERE id_time_real = 15;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 15;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(15, 'Lucas Chevalier', 'GOL', 80),
(15, 'Matvey Safonov', 'GOL', 83),
(15, 'Achraf Hakimi', 'LD', 88),
(15, 'Lucas Beraldo', 'ZAG', 79),
(15, 'Marquinhos', 'ZAG', 87),
(15, 'Lucas Hernández', 'ZAG', 81),
(15, 'Nuno Mendes', 'LE', 89),
(15, 'Willian Pacho', 'ZAG', 89),
(15, 'Fabián Ruiz', 'MC', 86),
(15, 'Vitinha', 'MC', 90),
(15, 'Warren Zaïre-Emery', 'MC', 83),
(15, 'João Neves', 'VOL', 88),
(15, 'Khvicha Kvaratskhelia', 'PE', 89),
(15, 'Ousmane Dembélé', 'PD', 90),
(15, 'Désiré Doué', 'PD', 86),
(15, 'Ferran Torres', 'ATA', 84);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 15 AND nome = 'Achraf Hakimi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 15 AND nome = 'Lucas Beraldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 15 AND nome = 'Lucas Beraldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 15 AND nome = 'Marquinhos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 15 AND nome = 'Marquinhos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 15 AND nome = 'Lucas Hernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 15 AND nome = 'Nuno Mendes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 15 AND nome = 'Willian Pacho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 15 AND nome = 'Fabián Ruiz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 15 AND nome = 'Fabián Ruiz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 15 AND nome = 'Vitinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 15 AND nome = 'Vitinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 15 AND nome = 'Warren Zaïre-Emery';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 15 AND nome = 'Warren Zaïre-Emery';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 15 AND nome = 'João Neves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 15 AND nome = 'Khvicha Kvaratskhelia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 15 AND nome = 'Khvicha Kvaratskhelia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 15 AND nome = 'Ousmane Dembélé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 15 AND nome = 'Ousmane Dembélé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 15 AND nome = 'Ousmane Dembélé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 15 AND nome = 'Désiré Doué';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 15 AND nome = 'Désiré Doué';

-- ---- Bayern de Munique (Clube, Alemanha) ---------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
-- Upamecano e Olise tem o mesmo perfil de posicao da Franca.
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(16, 'Bayern de Munique', 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/1b/FC_Bayern_M%C3%BCnchen_logo_%282017%29.svg/500px-FC_Bayern_M%C3%BCnchen_logo_%282017%29.svg.png', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#DC052D' WHERE id_time_real = 16;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 16;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(16, 'Manuel Neuer', 'GOL', 82),
(16, 'Jonas Urbig', 'GOL', 79),
(16, 'Dayot Upamecano', 'ZAG', 87),
(16, 'Jonathan Tah', 'ZAG', 87),
(16, 'Konrad Laimer', 'LD', 84),
(16, 'Kim Min-jae', 'ZAG', 83),
(16, 'Alphonso Davies', 'LE', 82),
(16, 'Nathaniel Brown', 'LE', 81),
(16, 'Joshua Kimmich', 'VOL', 87),
(16, 'Jamal Musiala', 'MAT', 86),
(16, 'Aleksandar Pavlović', 'VOL', 83),
(16, 'Ismael Saibari', 'MAT', 83),
(16, 'Harry Kane', 'ATA', 90),
(16, 'Michael Olise', 'MAT', 90),
(16, 'Luis Díaz', 'PE', 88),
(16, 'Serge Gnabry', 'PD', 83);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 16 AND nome = 'Dayot Upamecano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 16 AND nome = 'Konrad Laimer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 16 AND nome = 'Konrad Laimer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 16 AND nome = 'Alphonso Davies';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 16 AND nome = 'Nathaniel Brown';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 16 AND nome = 'Joshua Kimmich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 16 AND nome = 'Joshua Kimmich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 16 AND nome = 'Jamal Musiala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 16 AND nome = 'Jamal Musiala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 16 AND nome = 'Aleksandar Pavlović';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 16 AND nome = 'Ismael Saibari';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 16 AND nome = 'Ismael Saibari';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 16 AND nome = 'Harry Kane';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 16 AND nome = 'Michael Olise';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 16 AND nome = 'Michael Olise';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 16 AND nome = 'Michael Olise';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 16 AND nome = 'Luis Díaz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 16 AND nome = 'Luis Díaz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 16 AND nome = 'Serge Gnabry';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 16 AND nome = 'Serge Gnabry';

-- ---- Manchester City (Clube, Inglaterra) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(17, 'Manchester City', 'https://upload.wikimedia.org/wikipedia/pt/0/02/Manchester_City_Football_Club.png', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#6CABDD' WHERE id_time_real = 17;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 17;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(17, 'Gianluigi Donnarumma', 'GOL', 88),
(17, 'Gerónimo Rulli', 'GOL', 80),
(17, 'Rúben Dias', 'ZAG', 88),
(17, 'Marc Guéhi', 'ZAG', 84),
(17, 'Joško Gvardiol', 'ZAG', 85),
(17, 'Nico O''Reilly', 'LE', 82),
(17, 'Abdukodir Khusanov', 'ZAG', 81),
(17, 'Enzo Fernández', 'MC', 87),
(17, 'Rayan Cherki', 'MAT', 86),
(17, 'Phil Foden', 'MAT', 85),
(17, 'Elliot Anderson', 'MC', 84),
(17, 'Matheus Nunes', 'MC', 82),
(17, 'Erling Haaland', 'ATA', 91),
(17, 'Antoine Semenyo', 'PD', 84),
(17, 'Jérémy Doku', 'PE', 84),
(17, 'Iliman Ndiaye', 'PD', 82);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 17 AND nome = 'Joško Gvardiol';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 17 AND nome = 'Nico O''Reilly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 17 AND nome = 'Nico O''Reilly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 17 AND nome = 'Abdukodir Khusanov';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 17 AND nome = 'Enzo Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 17 AND nome = 'Rayan Cherki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 17 AND nome = 'Rayan Cherki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 17 AND nome = 'Phil Foden';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 17 AND nome = 'Phil Foden';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 17 AND nome = 'Elliot Anderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 17 AND nome = 'Matheus Nunes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 17 AND nome = 'Matheus Nunes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 17 AND nome = 'Antoine Semenyo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 17 AND nome = 'Antoine Semenyo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 17 AND nome = 'Jérémy Doku';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 17 AND nome = 'Iliman Ndiaye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 17 AND nome = 'Iliman Ndiaye';

-- ---- Inter de Milão (Clube, Itália) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(18, 'Inter de Milão', 'https://upload.wikimedia.org/wikipedia/commons/0/05/FC_Internazionale_Milano_2021.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0B3B8C' WHERE id_time_real = 18;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 18;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(18, 'Ivan Provedel', 'GOL', 83),
(18, 'Josep Martínez', 'GOL', 75),
(18, 'Alessandro Bastoni', 'ZAG', 86),
(18, 'Federico Dimarco', 'LE', 86),
(18, 'Manuel Akanji', 'ZAG', 83),
(18, 'John Stones', 'ZAG', 83),
(18, 'Benjamin Pavard', 'LD', 80),
(18, 'Nicolò Barella', 'MC', 86),
(18, 'Hakan Çalhanoğlu', 'VOL', 86),
(18, 'Piotr Zieliński', 'MC', 83),
(18, 'Henrikh Mkhitaryan', 'MC', 80),
(18, 'Curtis Jones', 'MC', 80),
(18, 'Lautaro Martínez', 'ATA', 88),
(18, 'Marcus Thuram', 'ATA', 85),
(18, 'Ange-Yoan Bonny', 'ATA', 79),
(18, 'Francesco Pio Esposito', 'ATA', 78);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 18 AND nome = 'Alessandro Bastoni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 18 AND nome = 'Federico Dimarco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 18 AND nome = 'Manuel Akanji';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 18 AND nome = 'John Stones';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 18 AND nome = 'Benjamin Pavard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 18 AND nome = 'Nicolò Barella';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 18 AND nome = 'Hakan Çalhanoğlu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 18 AND nome = 'Piotr Zieliński';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 18 AND nome = 'Henrikh Mkhitaryan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 18 AND nome = 'Curtis Jones';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 18 AND nome = 'Marcus Thuram';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 18 AND nome = 'Ange-Yoan Bonny';

-- ---------------------------------------------------------------------
-- POSICOES SECUNDARIAS
-- Cada jogador pode ter de 0 a 3 posicoes secundarias, onde rende o over
-- TOTAL (sem desconto de fora de posicao). Quem nao aparece aqui nao tem
-- nenhuma. Os ids seguem a ordem de insercao acima: 1-16 Corinthians,
-- 17-32 Milan, 33-48 São Paulo, 49-64 Barcelona, 65-80 Base Global,
-- 81-96 Santos, 97-112 Brasil (Selecao), 113-128 França (Selecao), 129-144 Portugal (Selecao), 145-160 Brasil 2002 (Selecao).
-- ---------------------------------------------------------------------
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) VALUES
-- Corinthians
(2, 'LE'), (2, 'PD'),                      -- Matheuzinho (LD)
(3, 'VOL'),                                -- Gabriel Paulista (ZAG)
(4, 'VOL'),                                -- Gustavo Henrique (ZAG)
(5, 'LD'), (5, 'PE'),                      -- Matheus Bidu (LE)
(6, 'ZAG'), (6, 'MC'),                     -- Raniele (VOL)
(7, 'MC'), (7, 'ZAG'),                     -- Allan (VOL)
(8, 'MC'), (8, 'PE'), (8, 'PD'),           -- Rodrigo Garro (MAT)
(9, 'VOL'), (9, 'MAT'),                    -- Breno Bidon (MC)
(10, 'MC'), (10, 'PE'), (10, 'PD'),        -- Matheus Pereira (MAT)
(11, 'PD'), (11, 'MAT'), (11, 'PE'),       -- André Carrillo (MC)
(12, 'PD'), (12, 'MAT'),                   -- Vitinho (PE)
(13, 'MAT'), (13, 'PE'), (13, 'PD'),       -- Memphis Depay (ATA)
(14, 'PD'), (14, 'PE'),                    -- Yuri Alberto (ATA)
(15, 'MAT'),                               -- Pedro Raul (ATA)
-- Milan
(18, 'PD'), (18, 'MC'),                   -- Saelemaekers (LD) versatil, joga de ponta e de meia
(21, 'LD'),                               -- Estupiñán (LE) tambem joga de lateral direito
(23, 'MC'),                               -- Bennacer (VOL) tambem joga de meia
(26, 'PE'), (26, 'ATA'), (26, 'MC'),      -- Pulisic (PD) o mais versatil do elenco
(28, 'PD'), (28, 'ATA'),                  -- Rafael Leão (PE) tambem joga do outro lado e centralizado
-- São Paulo
(34, 'LE'), (34, 'PD'),                    -- Wendell (LD)
(35, 'VOL'),                               -- Alan Franco (ZAG)
(36, 'VOL'),                               -- Rafael Toloi (ZAG)
(37, 'LD'), (37, 'PE'),                    -- Enzo Díaz (LE)
(38, 'MC'), (38, 'ZAG'),                   -- Danielzinho (VOL)
(39, 'VOL'), (39, 'MAT'),                  -- Marcos Antônio (MC)
(40, 'VOL'), (40, 'MAT'),                  -- Damián Bobadilla (MC)
(41, 'PE'), (41, 'MAT'),                   -- Gonzalo Tapia (PD)
(42, 'MAT'),                               -- Calleri (ATA)
(43, 'PD'), (43, 'MAT'), (43, 'MC'),       -- Ferreirinha (PE)
(45, 'LE'), (45, 'ZAG'),                   -- Cédric Soares (LD)
(46, 'LD'), (46, 'VOL'),                   -- Robert Arboleda (ZAG)
(47, 'PE'), (47, 'MAT'),                   -- Artur (PD)
(48, 'PD'), (48, 'MAT'),                   -- Luciano (ATA)
-- Barcelona
(50, 'ZAG'),                              -- Jules Koundé (LD) formado como zagueiro
(54, 'MC'),                               -- Frenkie de Jong (VOL) tambem joga de meia
(57, 'PE'), (57, 'ATA'),                  -- Lamine Yamal (PD) tambem joga do outro lado e centralizado
(59, 'PD'), (59, 'ATA'),                  -- Raphinha (PE) tambem joga do outro lado e centralizado
(63, 'PD'), (63, 'ATA'),                  -- Fermín López (MC) tambem joga aberto e centralizado
-- Base Global
(72, 'ZAG'), (72, 'MC'),                  -- Tarcísio Bueno (VOL) tambem cobre a zaga e o meio
(74, 'PD'), (74, 'PE'),                   -- Higino Salvatti (MC) tambem joga aberto pelos lados
-- Santos
(83, 'PD'), (83, 'LE'),                    -- Rodinei (LD)
(84, 'LE'),                                -- Luan Peres (ZAG)
(85, 'VOL'),                               -- Lucas Veríssimo (ZAG)
(86, 'VOL'),                               -- Gustavo Henrique (ZAG)
(87, 'LD'), (87, 'ZAG'),                   -- Escobar (LE)
(88, 'MC'), (88, 'ZAG'),                   -- Gabriel Menino (VOL)
(89, 'VOL'), (89, 'MAT'),                  -- Arthur (MC)
(90, 'VOL'),                               -- João Schmidt (MC)
(91, 'MC'), (91, 'PE'), (91, 'PD'),        -- Gabriel Bontempo (MAT)
(92, 'PE'), (92, 'MAT'), (92, 'MC'),       -- Rollheiser (PD)
(93, 'PE'), (93, 'PD'), (93, 'ATA'),       -- Neymar (MAT)
(94, 'MAT'), (94, 'PD'),                   -- Thaciano (ATA)
(95, 'PE'), (95, 'PD'),                    -- Everton Cebolinha (ATA)
(96, 'MAT'),                               -- Gabigol (ATA)
-- Brasil (Selecao)
(99, 'ZAG'), (99, 'LE'), (99, 'VOL'),      -- Danilo (LD)
(100, 'ZAG'), (100, 'MC'),                 -- Alex Sandro (LE)
(101, 'LD'), (101, 'VOL'),                 -- Marquinhos (ZAG)
(102, 'LE'),                               -- Gabriel Magalhães (ZAG)
(104, 'ZAG'), (104, 'MC'),                 -- Casemiro (VOL)
(105, 'MC'),                               -- Éderson (VOL)
(106, 'VOL'), (106, 'MAT'),                -- Bruno Guimarães (MC)
(107, 'MC'), (107, 'PE'), (107, 'ATA'),    -- Lucas Paquetá (MAT)
(108, 'PD'), (108, 'ATA'),                 -- Vinícius Júnior (PE)
(109, 'PE'), (109, 'PD'), (109, 'ATA'),    -- Neymar (MAT)
(110, 'PD'), (110, 'ATA'),                 -- Gabriel Martinelli (PE)
(111, 'PE'), (111, 'MAT'), (111, 'ATA'),   -- Raphinha (PD)
(112, 'PD'), (112, 'PE'),  -- Endrick (ATA)
-- França (Selecao)
(115, 'ZAG'),                              -- Jules Koundé (LD)
(116, 'PE'),                               -- Theo Hernández (LE)
(119, 'LD'),                               -- Dayot Upamecano (ZAG)
(120, 'ZAG'), (120, 'MC'),                 -- Aurélien Tchouaméni (VOL)
(121, 'MC'),                               -- N'Golo Kanté (VOL)
(122, 'VOL'), (122, 'MAT'),                -- Adrien Rabiot (MC)
(123, 'VOL'), (123, 'LD'),                 -- Warren Zaïre-Emery (MC)
(124, 'VOL'),                              -- Manu Koné (MC)
(125, 'PD'), (125, 'PE'), (125, 'MC'),     -- Michael Olise (MAT)
(126, 'PE'), (126, 'ATA'), (126, 'MAT'),   -- Ousmane Dembélé (PD)
(127, 'PD'), (127, 'ATA'),                 -- Bradley Barcola (PE)
(128, 'PE'), (128, 'PD'),                  -- Kylian Mbappé (ATA)
-- Portugal (Selecao)
(132, 'LE'),                               -- Gonçalo Inácio (ZAG)
(133, 'PE'),                               -- Nuno Mendes (LE)
(134, 'LE'),                               -- Diogo Dalot (LD)
(135, 'LE'), (135, 'MC'),                  -- João Cancelo (LD)
(136, 'MC'), (136, 'PD'),                  -- Bruno Fernandes (MAT)
(137, 'MAT'), (137, 'PD'), (137, 'VOL'),   -- Bernardo Silva (MC)
(138, 'VOL'), (138, 'MAT'),                -- Vitinha (MC)
(139, 'MC'),                               -- João Neves (VOL)
(140, 'MC'), (140, 'ZAG'),                 -- Rúben Neves (VOL)
(141, 'PE'),                               -- Cristiano Ronaldo (ATA)
(142, 'PD'), (142, 'ATA'),                 -- Rafael Leão (PE)
(143, 'MAT'),                              -- Gonçalo Ramos (ATA)
(144, 'PE'), (144, 'MAT'),                  -- Francisco Conceição (PD)
-- Brasil 2002 (Selecao)
(147, 'PD'),                               -- Cafu (LD)
(148, 'PE'),                               -- Roberto Carlos (LE)
(149, 'VOL'),                              -- Lúcio (ZAG)
(150, 'VOL'),                              -- Roque Júnior (ZAG)
(151, 'VOL'),                              -- Edmílson (ZAG)
(152, 'LE'), (152, 'PD'),                  -- Belletti (LD)
(153, 'ZAG'), (153, 'MC'),                 -- Gilberto Silva (VOL)
(154, 'VOL'), (154, 'MAT'),                -- Kléberson (MC)
(155, 'MAT'), (155, 'PD'), (155, 'ATA'),   -- Ronaldinho Gaúcho (PE)
(156, 'MAT'),                              -- Kaká (MC)
(157, 'MC'),                               -- Vampeta (VOL)
(158, 'MAT'),                              -- Ronaldo (ATA)
(159, 'ATA'), (159, 'PE'),                 -- Rivaldo (MAT)
(160, 'PD'), (160, 'MAT');                 -- Denílson (PE)

-- ---------------------------------------------------------------------
-- REGRA DE RARIDADE (a mesma esta em php/includes/funcoes.php)
--   forca >= 85 .......... Lendario
--   forca entre 78 e 84 .. Epico
--   forca entre 73 e 77 .. Raro
--   forca abaixo de 73 ... Comum
-- ---------------------------------------------------------------------
UPDATE jogadores SET raridade = CASE
    WHEN forca_geral >= 85 THEN 'Lendario'
    WHEN forca_geral >= 78 THEN 'Epico'
    WHEN forca_geral >= 73 THEN 'Raro'
    ELSE 'Comum'
END;

-- ---------------------------------------------------------------------
-- AJUSTE DE POSICOES: meia atacante (MAT) nos meias criativos e mesmo perfil de
-- posicao para o jogador que aparece em mais de um time (ex.: clube e selecao).
-- Cada jogador e achado pelo nome + time; as secundarias dele sao refeitas.
-- ---------------------------------------------------------------------
-- Frenkie de Jong (Holanda): MC | VOL
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Holanda' AND j.nome = 'Frenkie de Jong';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Frenkie de Jong';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Frenkie de Jong';
-- Frenkie de Jong (Barcelona): MC | VOL
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Barcelona' AND j.nome = 'Frenkie de Jong';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Frenkie de Jong';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Frenkie de Jong';
-- Tijjani Reijnders (Holanda): MC | MAT, VOL
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Holanda' AND j.nome = 'Tijjani Reijnders';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Tijjani Reijnders';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Tijjani Reijnders';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Tijjani Reijnders';
-- Teun Koopmeiners (Holanda): MC | VOL, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Holanda' AND j.nome = 'Teun Koopmeiners';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Teun Koopmeiners';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Teun Koopmeiners';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Teun Koopmeiners';
-- Cody Gakpo (Holanda): PE | ATA, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'PE' WHERE t.nome_time = 'Holanda' AND j.nome = 'Cody Gakpo';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Cody Gakpo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ATA' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Cody Gakpo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Cody Gakpo';
-- Memphis Depay (Holanda): ATA | MAT, PD, PE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ATA' WHERE t.nome_time = 'Holanda' AND j.nome = 'Memphis Depay';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Memphis Depay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Memphis Depay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PD' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Memphis Depay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Memphis Depay';
-- Jurriën Timber (Holanda): ZAG | LD, LE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ZAG' WHERE t.nome_time = 'Holanda' AND j.nome = 'Jurriën Timber';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'LD' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'LE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Holanda' AND j.nome = 'Jurriën Timber';
-- Jurriën Timber (Arsenal): ZAG | LD, LE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ZAG' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Jurriën Timber';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'LD' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Jurriën Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'LE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Jurriën Timber';
-- Martin Ødegaard (Arsenal): MAT | MC, PD
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MAT' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Martin Ødegaard';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Martin Ødegaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MC' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Martin Ødegaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PD' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Martin Ødegaard';
-- Eberechi Eze (Arsenal): MAT | MC, PE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MAT' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Eberechi Eze';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Eberechi Eze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MC' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Eberechi Eze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Eberechi Eze';
-- Mikel Merino (Arsenal): MC | VOL, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Mikel Merino';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Mikel Merino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Mikel Merino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Mikel Merino';
-- Bruno Guimarães (Arsenal): MC | MAT, VOL
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bruno Guimarães';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bruno Guimarães';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bruno Guimarães';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bruno Guimarães';
-- Bukayo Saka (Arsenal): PD | PE, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'PD' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bukayo Saka';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bukayo Saka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bukayo Saka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Bukayo Saka';
-- Kai Havertz (Arsenal): ATA | MAT, MC
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ATA' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Kai Havertz';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Kai Havertz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Kai Havertz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MC' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Kai Havertz';
-- Gabriel Magalhães (Arsenal): ZAG | LE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ZAG' WHERE t.nome_time = 'Arsenal' AND j.nome = 'Gabriel Magalhães';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Gabriel Magalhães';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'LE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Arsenal' AND j.nome = 'Gabriel Magalhães';
-- Christian Pulisic (Milan): PD | ATA, MAT, PE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'PD' WHERE t.nome_time = 'Milan' AND j.nome = 'Christian Pulisic';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Christian Pulisic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ATA' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Christian Pulisic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Christian Pulisic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Christian Pulisic';
-- Adrien Rabiot (Milan): MC | MAT, VOL
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Milan' AND j.nome = 'Adrien Rabiot';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Adrien Rabiot';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Adrien Rabiot';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Adrien Rabiot';
-- R. Loftus-Cheek (Milan): MC | MAT, VOL
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Milan' AND j.nome = 'R. Loftus-Cheek';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'R. Loftus-Cheek';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'R. Loftus-Cheek';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'R. Loftus-Cheek';
-- C. Nkunku (Milan): ATA | MAT, PE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ATA' WHERE t.nome_time = 'Milan' AND j.nome = 'C. Nkunku';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'C. Nkunku';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'C. Nkunku';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'C. Nkunku';
-- Gonçalo Ramos (Milan): ATA | MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'ATA' WHERE t.nome_time = 'Milan' AND j.nome = 'Gonçalo Ramos';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Gonçalo Ramos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Milan' AND j.nome = 'Gonçalo Ramos';
-- Pedri (Barcelona): MC | MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Barcelona' AND j.nome = 'Pedri';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Pedri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Pedri';
-- Dani Olmo (Barcelona): MAT | MC, PE
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MAT' WHERE t.nome_time = 'Barcelona' AND j.nome = 'Dani Olmo';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Dani Olmo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MC' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Dani Olmo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Dani Olmo';
-- Fermín López (Barcelona): MC | ATA, PD, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'MC' WHERE t.nome_time = 'Barcelona' AND j.nome = 'Fermín López';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Fermín López';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ATA' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Fermín López';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PD' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Fermín López';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Fermín López';
-- Lamine Yamal (Barcelona): PD | ATA, PE, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'PD' WHERE t.nome_time = 'Barcelona' AND j.nome = 'Lamine Yamal';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Lamine Yamal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ATA' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Lamine Yamal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Lamine Yamal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Lamine Yamal';
-- Raphinha (Barcelona): PD | PE, ATA, MAT
UPDATE jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real SET j.posicao = 'PD' WHERE t.nome_time = 'Barcelona' AND j.nome = 'Raphinha';
DELETE s FROM jogador_posicoes_secundarias s JOIN jogadores j ON j.id_jogador = s.id_jogador JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Raphinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Raphinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ATA' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Raphinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MAT' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Raphinha';
-- Eric García (Barcelona): VOL
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Eric García';
-- Alejandro Balde (Barcelona): PE
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Alejandro Balde';
-- Rodri (Barcelona): MC, ZAG
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MC' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Rodri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ZAG' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Rodri';
-- Andreas Christensen (Barcelona): VOL
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'VOL' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Andreas Christensen';
-- João Cancelo (Barcelona): MC, LE
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'MC' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'João Cancelo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'LE' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'João Cancelo';
-- Anthony Gordon (Barcelona): PD, ATA
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'PD' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Anthony Gordon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) SELECT j.id_jogador, 'ATA' FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real WHERE t.nome_time = 'Barcelona' AND j.nome = 'Anthony Gordon';

-- ---------------------------------------------------------------------
-- NIVEL DE FORCA DOS TIMES = media da forca dos seus jogadores
-- (calculado automaticamente, conforme pedido)
-- ---------------------------------------------------------------------
UPDATE times_reais t
SET t.nivel_forca = (
    SELECT ROUND(AVG(j.forca_geral))
    FROM jogadores j
    WHERE j.id_time_real = t.id_time_real
);

-- ---------------------------------------------------------------------
-- ESQUEMA PADRAO DE CADA TIME
-- O esquema que melhor encaixa no elenco: cada um dos 5 esquemas recebe uma
-- nota (media do over dos 11 titulares, mais pontos por jogador na posicao
-- natural, menos pontos por quem joga fora de posicao). Detalhes em
-- melhorEsquemaDoElenco(), em php/includes/funcoes.php. Quem nao aparece
-- aqui (Base Global) fica com o padrao 4-3-3.
-- ---------------------------------------------------------------------
UPDATE times_reais SET esquema_padrao = '4-2-3-1' WHERE nome_time IN ('França', 'Milan');
UPDATE times_reais SET esquema_padrao = '4-4-2'   WHERE nome_time IN ('Santos', 'Brasil');
UPDATE times_reais SET esquema_padrao = '3-5-2'   WHERE nome_time IN ('São Paulo', 'Corinthians', 'Barcelona', 'Portugal');

-- ---------------------------------------------------------------------
-- COR DE CADA TIME (cor da camisa titular). Quem nao aparece aqui
-- (Base Global) fica com o dourado do sistema.
-- ---------------------------------------------------------------------
UPDATE times_reais SET cor_principal = '#FFDC02' WHERE nome_time = 'Brasil';
UPDATE times_reais SET cor_principal = '#0055A4' WHERE nome_time = 'França';
UPDATE times_reais SET cor_principal = '#C8102E' WHERE nome_time = 'Portugal';
UPDATE times_reais SET cor_principal = '#F2F2F2' WHERE nome_time IN ('Corinthians', 'Santos');
UPDATE times_reais SET cor_principal = '#E4002B' WHERE nome_time = 'São Paulo';
UPDATE times_reais SET cor_principal = '#A50044' WHERE nome_time = 'Barcelona';
UPDATE times_reais SET cor_principal = '#E1001A' WHERE nome_time = 'Milan';

-- ---------------------------------------------------------------------
-- LIGA DE CADA TIME (filtro da escolha de times). Selecoes ficam na liga 5;
-- os clubes vao para a liga do pais deles. Time sem liga aparece em "Outros clubes".
-- ---------------------------------------------------------------------
UPDATE times_reais SET id_liga = 5 WHERE tipo = 'Selecao';
UPDATE times_reais SET id_liga = 1 WHERE tipo = 'Clube' AND pais_origem = 'Brasil';
UPDATE times_reais SET id_liga = 2 WHERE tipo = 'Clube' AND pais_origem = 'Inglaterra';
UPDATE times_reais SET id_liga = 3 WHERE tipo = 'Clube' AND pais_origem = 'Espanha';
UPDATE times_reais SET id_liga = 4 WHERE tipo = 'Clube' AND pais_origem = 'Itália';
UPDATE times_reais SET id_liga = 6 WHERE tipo = 'Clube' AND pais_origem = 'França';
UPDATE times_reais SET id_liga = 7 WHERE tipo = 'Clube' AND pais_origem = 'Alemanha';

-- =====================================================================
-- LOJA: pacotes (Figura 23 do TCC)
-- =====================================================================
INSERT INTO pacotes_loja (id_pacote, nome_pacote, custo_moedas, raridade_contida, quantidade_jogadores) VALUES
(1, 'Brasileirão',      20, 'Comum e Raro',   3),
(2, 'Libertadores',     30, 'Raro',           3),
(3, 'Premier League',   40, 'Raro e Épico',   4),
(4, 'Champions League', 50, 'Épico',          4),
(5, 'Copa do Mundo',    70, 'Lendário',       5);

-- Vincula quais cartas podem sair de cada pacote.
-- Usamos INSERT ... SELECT para nao precisar digitar centenas de linhas.

-- Pacote 1 (Brasileirão): jogadores brasileiros Comuns e Raros
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 1, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real
WHERE t.tipo = 'Clube' AND t.pais_origem = 'Brasil' AND j.raridade IN ('Comum', 'Raro');

-- Pacote 2 (Libertadores): jogadores brasileiros Raros e Epicos
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 2, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real
WHERE t.tipo = 'Clube' AND t.pais_origem = 'Brasil' AND j.raridade IN ('Raro', 'Epico');

-- Pacote 3 (Premier League): jogadores europeus Raros e Epicos
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 3, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real
WHERE t.tipo = 'Clube' AND t.pais_origem IN ('Itália', 'Espanha') AND j.raridade IN ('Raro', 'Epico');

-- Pacote 4 (Champions League): qualquer jogador Epico de clube
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 4, j.id_jogador FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real
WHERE t.tipo = 'Clube' AND j.raridade = 'Epico';

-- Pacote 5 (Copa do Mundo): Lendarios + os Epicos mais fortes (>= 83), de clubes
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 5, j.id_jogador FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real
WHERE t.tipo = 'Clube' AND j.forca_geral >= 83;

-- =====================================================================
-- USUARIO ADMIN (conta de teste local; a senha esta so como hash)
-- Recebe o elenco inicial igual ao cadastro: os jogadores do Base Global.
-- =====================================================================
INSERT INTO usuario (nome_usuario, email, senha) VALUES
('admin', 'admin@admin.com', '$2y$10$9NhR.1s90yRlYa4e2oapYuZZMtvoq12o4ZVDLZotq1zi1YGHYbGb6');

INSERT INTO colecao_usuario (id_usuario, id_jogador, quantidade_copias)
SELECT (SELECT id_usuario FROM usuario WHERE email = 'admin@admin.com'), j.id_jogador, 1
FROM jogadores j JOIN times_reais t ON t.id_time_real = j.id_time_real
WHERE t.disponivel_mundo = 0;

-- =====================================================================
-- FIM
-- =====================================================================
