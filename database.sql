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

-- ---------------------------------------------------------------------
-- TABELA: campeonatos  (FK -> usuario)
-- Campeonato do modo "Meu Time": o clube do usuario e mais 7 clubes do
-- Modo Mundo, todos contra todos, em 7 rodadas. Cada usuario tem no maximo
-- um campeonato 'Em andamento' por vez.
-- ---------------------------------------------------------------------
CREATE TABLE campeonatos (
    id_campeonato  INT          NOT NULL AUTO_INCREMENT,
    id_usuario     INT          NOT NULL,
    numero         INT          NOT NULL,              -- 1o, 2o, 3o... campeonato do usuario
    total_rodadas  INT          NOT NULL DEFAULT 7,
    rodada_atual   INT          NOT NULL DEFAULT 1,    -- proxima rodada a ser jogada
    situacao       ENUM('Em andamento','Finalizado') NOT NULL DEFAULT 'Em andamento',
    posicao_final  INT          NULL,                  -- colocacao do usuario quando termina
    premio_moedas  INT          NOT NULL DEFAULT 0,    -- premio pela colocacao final
    data_inicio    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_fim       DATETIME     NULL,
    PRIMARY KEY (id_campeonato),
    KEY idx_campeonatos_usuario (id_usuario, situacao),
    CONSTRAINT fk_campeonatos_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: campeonato_jogos  (FK -> campeonatos, times_reais, simulacoes_partidas)
-- Todos os jogos do campeonato, criados no inicio dele. id_mandante NULL
-- e o clube do usuario, que joga sempre em casa. Placar NULL = jogo ainda
-- nao disputado. id_partida liga o jogo do usuario a partida completa
-- (eventos e estatisticas) gravada em simulacoes_partidas.
-- ---------------------------------------------------------------------
CREATE TABLE campeonato_jogos (
    id_jogo         INT  NOT NULL AUTO_INCREMENT,
    id_campeonato   INT  NOT NULL,
    rodada          INT  NOT NULL,
    id_mandante     INT  NULL,
    id_visitante    INT  NOT NULL,
    gols_mandante   INT  NULL,
    gols_visitante  INT  NULL,
    id_partida      INT  NULL,
    PRIMARY KEY (id_jogo),
    KEY idx_jogos_rodada (id_campeonato, rodada),
    CONSTRAINT fk_jogos_campeonato FOREIGN KEY (id_campeonato)
        REFERENCES campeonatos (id_campeonato) ON DELETE CASCADE,
    CONSTRAINT fk_jogos_mandante FOREIGN KEY (id_mandante)
        REFERENCES times_reais (id_time_real) ON DELETE CASCADE,
    CONSTRAINT fk_jogos_visitante FOREIGN KEY (id_visitante)
        REFERENCES times_reais (id_time_real) ON DELETE CASCADE,
    CONSTRAINT fk_jogos_partida FOREIGN KEY (id_partida)
        REFERENCES simulacoes_partidas (id_partida) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================================
-- POPULACAO DOS DADOS - MODO MUNDO
-- =====================================================================
-- Cada time tem um bloco: primeiro o time (times_reais), depois os
-- jogadores. Regras:
--   * Time novo entra sempre no FIM desta secao, com o proximo id. Os ids
--     dos jogadores seguem a ordem deste arquivo, e a lista de POSICOES
--     SECUNDARIAS (mais abaixo) usa esses ids: mudar a ordem dos jogadores
--     faz as secundarias irem para o jogador errado.
--   * id_liga (filtro do Modo Mundo): 1 Brasileirão, 2 Premier League,
--     3 LaLiga, 4 Serie A, 5 Seleções, 6 Ligue 1, 7 Bundesliga.
--   * esquema_padrao: o esquema que melhor encaixa no elenco (ver
--     melhorEsquemaDoElenco(), em php/includes/funcoes.php).
--   * cor_principal: cor da camisa titular (pinta os jogadores no campo).
--   * Selecao (tipo = 'Selecao') so existe no Modo Mundo: nao sai nos pacotes.
--   * Jogador que esta em mais de um time (ex.: clube e selecao) tem o
--     mesmo over e a mesma posicao em todos eles.
--   * raridade e nivel_forca sao calculados mais abaixo, a partir do over.

-- ---- Corinthians (Clube, Brasil) ------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 1,
    nome_time        = 'Corinthians',
    escudo           = 'https://upload.wikimedia.org/wikipedia/pt/b/b4/Corinthians_simbolo.png',
    pais_origem      = 'Brasil',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#F2F2F2',
    id_liga          = 1,         -- Brasileirão
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(1, 'Hugo Souza',             'GOL', 79),
(1, 'Matheuzinho',            'LD',  75),
(1, 'Gabriel Paulista',       'ZAG', 73),
(1, 'Gustavo Henrique',       'ZAG', 72),
(1, 'Matheus Bidu',           'LE',  76),
(1, 'Raniele',                'VOL', 75),
(1, 'Allan',                  'VOL', 73),
(1, 'Rodrigo Garro',          'MAT', 80),
(1, 'Breno Bidon',            'MC',  77),
(1, 'Jesse Lingard',         'MAT', 77),
(1, 'André Carrillo',         'MC',  75),
(1, 'Kaio César',           'PD',  73),
(1, 'Memphis Depay',          'ATA', 80),
(1, 'Yuri Alberto',           'ATA', 80),
(1, 'Pedro Raul',             'ATA', 73),
(1, 'Kauê',                 'GOL', 69);

-- ---- Milan (Clube, Itália) ------------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 2,
    nome_time        = 'Milan',
    escudo           = 'https://www.ogol.com.br/img/logos/equipas_a_data/5356_logo__20260720120416.png',
    pais_origem      = 'Itália',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#E1001A',
    id_liga          = 4,         -- Serie A
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(2, 'Mike Maignan',           'GOL', 87),
(2, 'A. Saelemaekers',        'LD',  78),
(2, 'Fikayo Tomori',          'ZAG', 79),
(2, 'Matteo Gabbia',          'ZAG', 78),
(2, 'Pervis Estupiñán',       'LE',  77),
(2, 'Youssouf Fofana',        'VOL', 79),
(2, 'Ismaël Bennacer',        'VOL', 78),
(2, 'Adrien Rabiot',          'MC',  84),
(2, 'R. Loftus-Cheek',        'MC',  78),
(2, 'Christian Pulisic',      'PD',  84),
(2, 'Samuel Chukwueze',       'PD',  77),
(2, 'Rafael Leão',            'PE',  83),
(2, 'C. Nkunku',              'ATA', 79),
(2, 'Gonçalo Ramos',          'ATA', 78),
(2, 'Santiago Giménez',       'ATA', 77),
(2, 'P. Terracciano',         'GOL', 76);

-- ---- São Paulo (Clube, Brasil) --------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 3,
    nome_time        = 'São Paulo',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/4/4b/S%C3%A3o_Paulo_Futebol_Clube.png?utm_source=pt.wikipedia.org&utm_campaign=index&utm_content=original',
    pais_origem      = 'Brasil',
    tipo             = 'Clube',
    esquema_padrao   = '4-4-2',
    cor_principal    = '#E4002B',
    id_liga          = 1,         -- Brasileirão
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(3, 'Rafael',                 'GOL', 74),
(3, 'Wendell',                'LD',  75),
(3, 'Sabino',                'ZAG', 74),
(3, 'Rafael Toloi',           'ZAG', 73),
(3, 'Enzo Díaz',              'LE',  75),
(3, 'Pablo Maia',            'VOL', 75),
(3, 'Marcos Antônio',         'MC',  77),
(3, 'Damián Bobadilla',       'MC',  75),
(3, 'Lucas Moura',           'PD',  77),
(3, 'Calleri',                'ATA', 76),
(3, 'Ferreirinha',            'PE',  76),
(3, 'Carlos Coronel',         'GOL', 72),
(3, 'Cédric Soares',          'LD',  71),
(3, 'Robert Arboleda',        'ZAG', 74),
(3, 'Artur',                  'PD',  73),
(3, 'Luciano',                'ATA', 75);

-- ---- Barcelona (Clube, Espanha) -------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 4,
    nome_time        = 'Barcelona',
    escudo           = 'https://assets.football-logos.cc/logos/spain/1500x1500/barcelona.8e8b43a3.png',
    pais_origem      = 'Espanha',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#A50044',
    id_liga          = 3,         -- LaLiga
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(4, 'Joan García',            'GOL', 86),
(4, 'Jules Koundé',           'LD',  85),
(4, 'Pau Cubarsí',            'ZAG', 86),
(4, 'Eric García',            'ZAG', 85),
(4, 'Alejandro Balde',        'LE',  82),
(4, 'Frenkie de Jong',        'MC',  86),
(4, 'Pedri',                  'MC',  90),
(4, 'Dani Olmo',              'MAT', 84),
(4, 'Lamine Yamal',           'PD',  90),
(4, 'Rodri',                  'VOL', 90),
(4, 'Raphinha',               'PD',  88),
(4, 'Wojciech Szczęsny',      'GOL', 81),
(4, 'Andreas Christensen',    'ZAG', 79),
(4, 'João Cancelo',           'LD',  83),
(4, 'Fermín López',           'MC',  85),
(4, 'Anthony Gordon',         'PE',  82);

-- ---- Base Global (Clube, Inicial) -----------------------------------
-- Elenco inicial que todo usuario novo ganha: jogadores ficticios, de forca
-- modesta (63 a 73), para montar um time e jogar logo depois do cadastro.
-- Nao aparece no Modo Mundo (disponivel_mundo = 0) e nao sai nos pacotes da
-- loja: o pais 'Inicial' fica fora dos pacotes por pais, e nenhum jogador
-- tem over de Epico ou mais para os pacotes Champions League e Copa do Mundo.
INSERT INTO times_reais SET
    id_time_real     = 5,
    nome_time        = 'Base Global',
    escudo           = 'escudo_padrao.webp',
    pais_origem      = 'Inicial',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#C9962F',
    id_liga          = NULL,      -- sem liga
    disponivel_mundo = 0;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(5, 'Ubiratan Alves',         'GOL', 68),
(5, 'Nilso Barreto',          'GOL', 63),
(5, 'Cleiton Mafra',          'LD',  69),
(5, 'Jandir Sequeira',        'LE',  68),
(5, 'Décio Marangoni',        'ZAG', 70),
(5, 'Valter Pontes',          'ZAG', 68),
(5, 'Aristides Fão',          'ZAG', 65),
(5, 'Tarcísio Bueno',         'VOL', 73),
(5, 'Edmar Cavalli',          'VOL', 66),
(5, 'Higino Salvatti',        'MC',  73),
(5, 'Wandeco Prates',         'MC',  70),
(5, 'Osmar Trindade',         'MC',  66),
(5, 'Juvenal Braga',          'PD',  73),
(5, 'Sidnei Vasques',         'PE',  69),
(5, 'Rogério Manchini',       'ATA', 73),
(5, 'Bady Corrêa',            'ATA', 67);

-- ---- Santos (Clube, Brasil) -----------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 6,
    nome_time        = 'Santos',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/0/0e/Santos_Futebol_Clube_logo_%28with_stars_and_crown%29.png',
    pais_origem      = 'Brasil',
    tipo             = 'Clube',
    esquema_padrao   = '4-2-3-1',
    cor_principal    = '#F2F2F2',
    id_liga          = 1,         -- Brasileirão
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(6, 'Gabriel Brazão',         'GOL', 76),
(6, 'João Paulo',           'GOL', 73),
(6, 'Rodinei',                'LD',  76),
(6, 'Luan Peres',             'ZAG', 76),
(6, 'Lucas Veríssimo',        'ZAG', 78),
(6, 'Willian Arão',         'ZAG', 74),
(6, 'Escobar',                'LE',  72),
(6, 'Gabriel Menino',         'VOL', 75),
(6, 'Arthur',                 'MC',  76),
(6, 'João Schmidt',           'MC',  74),
(6, 'Gabriel Bontempo',       'MAT', 72),
(6, 'Rollheiser',             'PD',  75),
(6, 'Neymar',                 'MAT', 82),
(6, 'Philippe Coutinho',     'MAT', 77),
(6, 'Everton Cebolinha',      'ATA', 78),
(6, 'Gabigol',                'ATA', 79);

-- ---- Brasil (Seleção, Brasil) ---------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 7,
    nome_time        = 'Brasil',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/9/99/Brazilian_Football_Confederation_logo.svg',
    pais_origem      = 'Brasil',
    tipo             = 'Selecao',
    esquema_padrao   = '4-4-2',
    cor_principal    = '#FFDC02',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(7, 'Alisson',                'GOL', 87),
(7, 'Ederson',                'GOL', 88),
(7, 'Danilo',                 'LD',  79),
(7, 'Alex Sandro',            'LE',  77),
(7, 'Marquinhos',             'ZAG', 87),
(7, 'Gabriel Magalhães',      'ZAG', 86),
(7, 'Bremer',                 'ZAG', 84),
(7, 'Casemiro',               'VOL', 83),
(7, 'Éderson',                'VOL', 82),
(7, 'Bruno Guimarães',        'MC',  85),
(7, 'Lucas Paquetá',          'MAT', 81),
(7, 'Vinícius Júnior',        'PE',  91),
(7, 'Neymar',                 'MAT', 82),
(7, 'Gabriel Martinelli',     'PE',  84),
(7, 'Raphinha',               'PD',  88),
(7, 'Endrick',                'ATA', 83);

-- ---- França (Seleção, França) ---------------------------------------
-- Elenco da Copa do Mundo 2026.
INSERT INTO times_reais SET
    id_time_real     = 8,
    nome_time        = 'França',
    escudo           = 'https://upload.wikimedia.org/wikipedia/en/1/12/France_national_football_team_seal.svg',
    pais_origem      = 'França',
    tipo             = 'Selecao',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#0055A4',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(8, 'Mike Maignan',           'GOL', 87),
(8, 'Brice Samba',            'GOL', 79),
(8, 'Jules Koundé',           'LD',  85),
(8, 'Theo Hernández',         'LE',  85),
(8, 'William Saliba',         'ZAG', 87),
(8, 'Ibrahima Konaté',        'ZAG', 85),
(8, 'Dayot Upamecano',        'ZAG', 87),
(8, 'Aurélien Tchouaméni',    'VOL', 86),
(8, 'N''Golo Kanté',          'VOL', 82),
(8, 'Adrien Rabiot',          'MC',  84),
(8, 'Warren Zaïre-Emery',     'MC',  83),
(8, 'Manu Koné',              'MC',  80),
(8, 'Michael Olise',          'MAT', 90),
(8, 'Ousmane Dembélé',        'PD',  90),
(8, 'Bradley Barcola',        'PE',  83),
(8, 'Kylian Mbappé',          'ATA', 94);

-- ---- Portugal (Seleção, Portugal) -----------------------------------
-- Elenco da Copa do Mundo 2026.
INSERT INTO times_reais SET
    id_time_real     = 9,
    nome_time        = 'Portugal',
    escudo           = 'https://upload.wikimedia.org/wikipedia/en/e/e4/Portugal_national_football_team_logo.svg',
    pais_origem      = 'Portugal',
    tipo             = 'Selecao',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#C8102E',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(9, 'Diogo Costa',            'GOL', 85),
(9, 'Rui Silva',              'GOL', 79),
(9, 'Rúben Dias',             'ZAG', 88),
(9, 'Gonçalo Inácio',         'ZAG', 82),
(9, 'Nuno Mendes',            'LE',  89),
(9, 'Diogo Dalot',            'LD',  80),
(9, 'João Cancelo',           'LD',  83),
(9, 'Bruno Fernandes',        'MAT', 86),
(9, 'Bernardo Silva',         'MC',  87),
(9, 'Vitinha',                'MC',  90),
(9, 'João Neves',             'VOL', 88),
(9, 'Rúben Neves',            'VOL', 82),
(9, 'Cristiano Ronaldo',      'ATA', 86),
(9, 'Rafael Leão',            'PE',  83),
(9, 'Gonçalo Ramos',          'ATA', 78),
(9, 'Francisco Conceição',    'PD',  80);

-- ---- Brasil 2002 (Seleção, Brasil) ----------------------------------
-- Elenco pentacampeao do mundo (Copa de 2002).
INSERT INTO times_reais SET
    id_time_real     = 10,
    nome_time        = 'Brasil 2002',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/9/99/Brazilian_Football_Confederation_logo.svg',
    pais_origem      = 'Brasil',
    tipo             = 'Selecao',
    esquema_padrao   = '4-2-3-1',
    cor_principal    = '#C9962F',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(10, 'Marcos',                 'GOL', 86),
(10, 'Dida',                   'GOL', 80),
(10, 'Cafu',                   'LD',  90),
(10, 'Roberto Carlos',         'LE',  90),
(10, 'Lúcio',                  'ZAG', 86),
(10, 'Roque Júnior',           'ZAG', 82),
(10, 'Edmílson',               'ZAG', 83),
(10, 'Belletti',               'LD',  80),
(10, 'Gilberto Silva',         'VOL', 85),
(10, 'Kléberson',              'MC',  80),
(10, 'Ronaldinho Gaúcho',      'PE',  91),
(10, 'Kaká',                   'MC',  80),
(10, 'Vampeta',                'VOL', 76),
(10, 'Ronaldo',                'ATA', 96),
(10, 'Rivaldo',                'MAT', 92),
(10, 'Denílson',               'PE',  79);

-- ---- Holanda (Seleção, Holanda) -------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 11,
    nome_time        = 'Holanda',
    escudo           = 'https://upload.wikimedia.org/wikipedia/pt/a/a1/Netherlands_national_football_team_logo_2017.png',
    pais_origem      = 'Holanda',
    tipo             = 'Selecao',
    esquema_padrao   = '3-5-2',
    cor_principal    = '#F36C21',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(11, 'Bart Verbruggen',        'GOL', 80),
(11, 'Mark Flekken',           'GOL', 77),
(11, 'Virgil van Dijk',        'ZAG', 88),
(11, 'Denzel Dumfries',        'LD',  83),
(11, 'Micky van de Ven',       'ZAG', 82),
(11, 'Jurriën Timber',         'ZAG', 84),
(11, 'Nathan Aké',             'ZAG', 81),
(11, 'Frenkie de Jong',        'MC',  86),
(11, 'Ryan Gravenberch',       'MC',  85),
(11, 'Tijjani Reijnders',      'MC',  84),
(11, 'Teun Koopmeiners',       'MC',  79),
(11, 'Cody Gakpo',             'PE',  82),
(11, 'Memphis Depay',          'ATA', 80),
(11, 'Donyell Malen',          'PD',  82),
(11, 'Crysencio Summerville',  'PE',  80),
(11, 'Brian Brobbey',          'ATA', 77);

-- ---- Arsenal (Clube, Inglaterra) ------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 12,
    nome_time        = 'Arsenal',
    escudo           = 'https://thumb.wikimedia.org/wikipedia/pt/thumb/5/53/Arsenal_FC.svg/1280px-Arsenal_FC.svg.png',
    pais_origem      = 'Inglaterra',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#EF0107',
    id_liga          = 2,         -- Premier League
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(12, 'David Raya',             'GOL', 87),
(12, 'Kepa Arrizabalaga',      'GOL', 78),
(12, 'William Saliba',         'ZAG', 87),
(12, 'Ben White',              'LD',  83),
(12, 'Gabriel Magalhães',      'ZAG', 86),
(12, 'Jurriën Timber',         'ZAG', 84),
(12, 'Riccardo Calafiori',     'LE',  82),
(12, 'Martin Ødegaard',        'MAT', 86),
(12, 'Eberechi Eze',           'MAT', 84),
(12, 'Mikel Merino',           'MC',  83),
(12, 'Martín Zubimendi',       'VOL', 84),
(12, 'Bruno Guimarães',        'MC',  85),
(12, 'Declan Rice',            'VOL', 88),
(12, 'Bukayo Saka',            'PD',  87),
(12, 'Viktor Gyökeres',        'ATA', 85),
(12, 'Kai Havertz',            'ATA', 82);

-- ---- Flamengo (Clube, Brasil) ---------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 13,
    nome_time        = 'Flamengo',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/2/22/Logo_Flamengo_crest_1980-2018.png',
    pais_origem      = 'Brasil',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#C52613',
    id_liga          = 1,         -- Brasileirão
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(13, 'Agustín Rossi',          'GOL', 80),
(13, 'Andrew',                 'GOL', 75),
(13, 'Léo Ortiz',              'ZAG', 80),
(13, 'Léo Pereira',            'ZAG', 80),
(13, 'Danilo',                 'LD',  79),
(13, 'Alex Sandro',            'LE',  77),
(13, 'Emerson Royal',          'LD',  76),
(13, 'Giorgian de Arrascaeta', 'MAT', 83),
(13, 'Lucas Paquetá',          'MAT', 81),
(13, 'Nicolás de la Cruz',     'MC',  80),
(13, 'Jorginho',              'VOL', 79),
(13, 'Erick Pulgar',           'VOL', 78),
(13, 'Pedro',                  'ATA', 81),
(13, 'Samuel Lino',            'PE',  80),
(13, 'Luiz Araújo',            'PD',  77),
(13, 'Gonzalo Plata',         'PD',  78);

-- ---- Real Madrid (Clube, Espanha) -----------------------------------
INSERT INTO times_reais SET
    id_time_real     = 14,
    nome_time        = 'Real Madrid',
    escudo           = 'https://upload.wikimedia.org/wikipedia/pt/9/98/Real_Madrid.png',
    pais_origem      = 'Espanha',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#F2F2F2',
    id_liga          = 3,         -- LaLiga
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(14, 'Thibaut Courtois',       'GOL', 90),
(14, 'Andriy Lunin',           'GOL', 80),
(14, 'Marc Cucurella',         'LE',  86),
(14, 'Éder Militão',           'ZAG', 84),
(14, 'Ibrahima Konaté',        'ZAG', 85),
(14, 'Trent Alexander-Arnold', 'LD',  84),
(14, 'Antonio Rüdiger',        'ZAG', 83),
(14, 'Jude Bellingham',        'MAT', 90),
(14, 'Federico Valverde',      'MC',  87),
(14, 'Bernardo Silva',         'MC',  87),
(14, 'Aurélien Tchouaméni',    'VOL', 86),
(14, 'Arda Güler',             'MAT', 83),
(14, 'Kylian Mbappé',          'ATA', 94),
(14, 'Vinícius Júnior',        'PE',  91),
(14, 'Rodrygo',                'PD',  84),
(14, 'Endrick',                'ATA', 83);

-- ---- PSG (Clube, França) --------------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 15,
    nome_time        = 'PSG',
    escudo           = 'https://upload.wikimedia.org/wikipedia/en/thumb/a/a7/Paris_Saint-Germain_F.C..svg/500px-Paris_Saint-Germain_F.C..svg.png',
    pais_origem      = 'França',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#004170',
    id_liga          = 6,         -- Ligue 1
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(15, 'Lucas Chevalier',        'GOL', 80),
(15, 'Matvey Safonov',         'GOL', 83),
(15, 'Achraf Hakimi',          'LD',  88),
(15, 'Lucas Beraldo',          'ZAG', 79),
(15, 'Marquinhos',             'ZAG', 87),
(15, 'Lucas Hernández',        'ZAG', 81),
(15, 'Nuno Mendes',            'LE',  89),
(15, 'Willian Pacho',          'ZAG', 89),
(15, 'Fabián Ruiz',            'MC',  86),
(15, 'Vitinha',                'MC',  90),
(15, 'Warren Zaïre-Emery',     'MC',  83),
(15, 'João Neves',             'VOL', 88),
(15, 'Khvicha Kvaratskhelia',  'PE',  89),
(15, 'Ousmane Dembélé',        'PD',  90),
(15, 'Désiré Doué',            'PD',  86),
(15, 'Ferran Torres',          'ATA', 84);

-- ---- Bayern de Munique (Clube, Alemanha) ----------------------------
INSERT INTO times_reais SET
    id_time_real     = 16,
    nome_time        = 'Bayern de Munique',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/1b/FC_Bayern_M%C3%BCnchen_logo_%282017%29.svg/500px-FC_Bayern_M%C3%BCnchen_logo_%282017%29.svg.png',
    pais_origem      = 'Alemanha',
    tipo             = 'Clube',
    esquema_padrao   = '4-2-3-1',
    cor_principal    = '#DC052D',
    id_liga          = 7,         -- Bundesliga
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(16, 'Manuel Neuer',           'GOL', 82),
(16, 'Jonas Urbig',            'GOL', 79),
(16, 'Dayot Upamecano',        'ZAG', 87),
(16, 'Jonathan Tah',           'ZAG', 87),
(16, 'Konrad Laimer',          'LD',  84),
(16, 'Kim Min-jae',            'ZAG', 83),
(16, 'Alphonso Davies',        'LE',  82),
(16, 'Nathaniel Brown',        'LE',  81),
(16, 'Joshua Kimmich',         'VOL', 87),
(16, 'Jamal Musiala',          'MAT', 86),
(16, 'Aleksandar Pavlović',    'VOL', 83),
(16, 'Ismael Saibari',         'MAT', 83),
(16, 'Harry Kane',             'ATA', 90),
(16, 'Michael Olise',          'MAT', 90),
(16, 'Luis Díaz',              'PE',  88),
(16, 'Serge Gnabry',           'PD',  83);

-- ---- Manchester City (Clube, Inglaterra) ----------------------------
INSERT INTO times_reais SET
    id_time_real     = 17,
    nome_time        = 'Manchester City',
    escudo           = 'https://upload.wikimedia.org/wikipedia/pt/0/02/Manchester_City_Football_Club.png',
    pais_origem      = 'Inglaterra',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#6CABDD',
    id_liga          = 2,         -- Premier League
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(17, 'Gianluigi Donnarumma',   'GOL', 88),
(17, 'Gerónimo Rulli',         'GOL', 80),
(17, 'Rúben Dias',             'ZAG', 88),
(17, 'Marc Guéhi',             'ZAG', 84),
(17, 'Joško Gvardiol',         'ZAG', 85),
(17, 'Nico O''Reilly',         'LE',  82),
(17, 'Abdukodir Khusanov',     'ZAG', 81),
(17, 'Enzo Fernández',         'MC',  87),
(17, 'Rayan Cherki',           'MAT', 86),
(17, 'Phil Foden',             'MAT', 85),
(17, 'Elliot Anderson',        'MC',  84),
(17, 'Matheus Nunes',          'MC',  82),
(17, 'Erling Haaland',         'ATA', 91),
(17, 'Antoine Semenyo',        'PD',  84),
(17, 'Jérémy Doku',            'PE',  84),
(17, 'Iliman Ndiaye',          'PD',  82);

-- ---- Inter de Milão (Clube, Itália) ---------------------------------
INSERT INTO times_reais SET
    id_time_real     = 18,
    nome_time        = 'Inter de Milão',
    escudo           = 'https://upload.wikimedia.org/wikipedia/commons/0/05/FC_Internazionale_Milano_2021.svg',
    pais_origem      = 'Itália',
    tipo             = 'Clube',
    esquema_padrao   = '3-5-2',
    cor_principal    = '#0B3B8C',
    id_liga          = 4,         -- Serie A
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(18, 'Ivan Provedel',          'GOL', 83),
(18, 'Josep Martínez',         'GOL', 75),
(18, 'Alessandro Bastoni',     'ZAG', 86),
(18, 'Federico Dimarco',       'LE',  86),
(18, 'Manuel Akanji',          'ZAG', 83),
(18, 'John Stones',            'ZAG', 83),
(18, 'Benjamin Pavard',        'LD',  80),
(18, 'Nicolò Barella',         'MC',  86),
(18, 'Hakan Çalhanoğlu',       'VOL', 86),
(18, 'Piotr Zieliński',        'MC',  83),
(18, 'Henrikh Mkhitaryan',     'MC',  80),
(18, 'Curtis Jones',           'MC',  80),
(18, 'Lautaro Martínez',       'ATA', 88),
(18, 'Marcus Thuram',          'ATA', 85),
(18, 'Ange-Yoan Bonny',        'ATA', 79),
(18, 'Francesco Pio Esposito', 'ATA', 78);
-- ---- Red Bull Bragantino (Clube, Brasil) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(19, 'Red Bull Bragantino', 'https://upload.wikimedia.org/wikipedia/pt/9/9e/RedBullBragantino.png', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 19;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 19;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(19, 'Cleiton', 'GOL', 75),
(19, 'Tiago Volpi', 'GOL', 73),
(19, 'Agustín Sant''Anna', 'LD', 72),
(19, 'Juninho Capixaba', 'LE', 75),
(19, 'Gustavo Marques', 'ZAG', 74),
(19, 'Alix', 'ZAG', 72),
(19, 'Guzmán Rodríguez', 'ZAG', 72),
(19, 'Rodriguinho', 'MAT', 72),
(19, 'Fabinho', 'VOL', 72),
(19, 'Ignacio Sosa', 'MC', 73),
(19, 'Eric Ramires', 'MC', 73),
(19, 'Gabriel', 'VOL', 70),
(19, 'Isidro Pitta', 'ATA', 75),
(19, 'Lucas Barbosa', 'PD', 74),
(19, 'Henry Mosquera', 'PE', 73),
(19, 'Vinicinho', 'PE', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 19 AND nome = 'Agustín Sant''Anna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 19 AND nome = 'Agustín Sant''Anna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 19 AND nome = 'Rodriguinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 19 AND nome = 'Rodriguinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 19 AND nome = 'Fabinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 19 AND nome = 'Ignacio Sosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 19 AND nome = 'Eric Ramires';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 19 AND nome = 'Eric Ramires';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 19 AND nome = 'Gabriel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 19 AND nome = 'Lucas Barbosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 19 AND nome = 'Lucas Barbosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 19 AND nome = 'Henry Mosquera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 19 AND nome = 'Henry Mosquera';

-- ---- Palmeiras (Clube, Brasil) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(20, 'Palmeiras', 'https://upload.wikimedia.org/wikipedia/commons/6/68/Sociedade_Esportiva_Palmeiras_logo_%281_red_star%29.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#006437' WHERE id_time_real = 20;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 20;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(20, 'Carlos Miguel', 'GOL', 78),
(20, 'Marcelo Lomba', 'GOL', 70),
(20, 'Agustín Giay', 'LD', 76),
(20, 'Joaquín Piquerez', 'LE', 79),
(20, 'Gustavo Gómez', 'ZAG', 80),
(20, 'Alexander Barboza', 'ZAG', 77),
(20, 'Khellven', 'LD', 74),
(20, 'Andreas Pereira', 'MC', 80),
(20, 'Mauricio', 'MAT', 77),
(20, 'Marlon Freitas', 'VOL', 78),
(20, 'Lucas Evangelista', 'MC', 75),
(20, 'Emiliano Martínez', 'VOL', 76),
(20, 'José Manuel López', 'ATA', 79),
(20, 'Vitor Roque', 'ATA', 79),
(20, 'Jhon Arias', 'PD', 81),
(20, 'Ramón Sosa', 'PE', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 20 AND nome = 'Agustín Giay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 20 AND nome = 'Agustín Giay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 20 AND nome = 'Joaquín Piquerez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 20 AND nome = 'Joaquín Piquerez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 20 AND nome = 'Alexander Barboza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 20 AND nome = 'Khellven';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 20 AND nome = 'Andreas Pereira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 20 AND nome = 'Andreas Pereira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 20 AND nome = 'Mauricio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 20 AND nome = 'Mauricio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 20 AND nome = 'Marlon Freitas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 20 AND nome = 'Lucas Evangelista';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 20 AND nome = 'Lucas Evangelista';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 20 AND nome = 'Emiliano Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 20 AND nome = 'Vitor Roque';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 20 AND nome = 'Jhon Arias';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 20 AND nome = 'Jhon Arias';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 20 AND nome = 'Ramón Sosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 20 AND nome = 'Ramón Sosa';

-- ---- Athletico-PR (Clube, Brasil) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(21, 'Athletico-PR', 'https://upload.wikimedia.org/wikipedia/commons/4/43/Athletico_Paranaense_%28Logo_2019%29.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#C8102E' WHERE id_time_real = 21;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 21;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(21, 'Mycael', 'GOL', 72),
(21, 'Santos', 'GOL', 73),
(21, 'Gastón Benavídez', 'LD', 72),
(21, 'Lucas Esquivel', 'LE', 73),
(21, 'Arthur Dias', 'ZAG', 72),
(21, 'Carlos Terán', 'ZAG', 72),
(21, 'Gilberto', 'LD', 71),
(21, 'Juan Portilla', 'MC', 72),
(21, 'João Cruz', 'MC', 71),
(21, 'Bruno Zapelli', 'MAT', 73),
(21, 'Dudu', 'MAT', 72),
(21, 'Jádson', 'MC', 70),
(21, 'Kevin Viveros', 'ATA', 75),
(21, 'Kerwin Vargas', 'PD', 72),
(21, 'Leozinho', 'PD', 71),
(21, 'Jorge Rivaldo', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 21 AND nome = 'Gastón Benavídez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 21 AND nome = 'Lucas Esquivel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 21 AND nome = 'Lucas Esquivel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 21 AND nome = 'Arthur Dias';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 21 AND nome = 'Juan Portilla';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 21 AND nome = 'João Cruz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 21 AND nome = 'Bruno Zapelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 21 AND nome = 'Bruno Zapelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 21 AND nome = 'Dudu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 21 AND nome = 'Dudu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 21 AND nome = 'Jádson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 21 AND nome = 'Jádson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 21 AND nome = 'Kevin Viveros';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 21 AND nome = 'Kerwin Vargas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 21 AND nome = 'Kerwin Vargas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 21 AND nome = 'Leozinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 21 AND nome = 'Leozinho';

-- ---- Cruzeiro (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(22, 'Cruzeiro', 'https://upload.wikimedia.org/wikipedia/commons/9/90/Cruzeiro_Esporte_Clube_%28logo%29.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0033A0' WHERE id_time_real = 22;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 22;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(22, 'Otávio', 'GOL', 73),
(22, 'Cássio', 'GOL', 74),
(22, 'William', 'LD', 76),
(22, 'Gabriel Rojas', 'LE', 74),
(22, 'Fabrício Bruno', 'ZAG', 78),
(22, 'Jonathan Jesus', 'ZAG', 75),
(22, 'Lucas Villalba', 'ZAG', 74),
(22, 'Matheus Pereira', 'MAT', 81),
(22, 'Gerson', 'MC', 80),
(22, 'Matheus Henrique', 'MC', 77),
(22, 'Lucas Romero', 'VOL', 76),
(22, 'Zé Lucas', 'VOL', 72),
(22, 'Kaio Jorge', 'ATA', 79),
(22, 'Luis Sinisterra', 'PE', 77),
(22, 'Luciano Rodríguez', 'ATA', 75),
(22, 'Gabriel Pec', 'PD', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 22 AND nome = 'Gabriel Rojas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 22 AND nome = 'Lucas Villalba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 22 AND nome = 'Matheus Pereira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 22 AND nome = 'Matheus Pereira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 22 AND nome = 'Gerson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 22 AND nome = 'Matheus Henrique';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 22 AND nome = 'Matheus Henrique';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 22 AND nome = 'Lucas Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 22 AND nome = 'Zé Lucas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 22 AND nome = 'Luis Sinisterra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 22 AND nome = 'Luciano Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 22 AND nome = 'Luciano Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 22 AND nome = 'Gabriel Pec';

-- ---- Fluminense (Clube, Brasil) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(23, 'Fluminense', 'https://upload.wikimedia.org/wikipedia/commons/1/12/Fluminense_Football_Club.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#8A1538' WHERE id_time_real = 23;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 23;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(23, 'Vitor Eudes', 'GOL', 70),
(23, 'Fábio', 'GOL', 72),
(23, 'Guga', 'LD', 73),
(23, 'Guilherme Arana', 'LE', 77),
(23, 'Juan Pablo Freytes', 'ZAG', 75),
(23, 'Thiago Silva', 'ZAG', 79),
(23, 'Ignácio', 'ZAG', 74),
(23, 'Martinelli', 'VOL', 77),
(23, 'Hércules', 'MC', 75),
(23, 'Luciano Acosta', 'MAT', 80),
(23, 'Jefferson Savarino', 'MAT', 77),
(23, 'Nonato', 'MC', 74),
(23, 'John Kennedy', 'ATA', 75),
(23, 'Agustín Canobbio', 'PD', 77),
(23, 'Rodrigo Castillo', 'ATA', 72),
(23, 'Kevin Serna', 'PD', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 23 AND nome = 'Guga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 23 AND nome = 'Guga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 23 AND nome = 'Guilherme Arana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 23 AND nome = 'Juan Pablo Freytes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 23 AND nome = 'Martinelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 23 AND nome = 'Martinelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 23 AND nome = 'Hércules';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 23 AND nome = 'Hércules';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 23 AND nome = 'Luciano Acosta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 23 AND nome = 'Jefferson Savarino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 23 AND nome = 'Jefferson Savarino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 23 AND nome = 'Nonato';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 23 AND nome = 'Nonato';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 23 AND nome = 'Agustín Canobbio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 23 AND nome = 'Agustín Canobbio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 23 AND nome = 'Kevin Serna';

-- ---- Atlético-MG (Clube, Brasil) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(24, 'Atlético-MG', 'https://upload.wikimedia.org/wikipedia/commons/2/27/Clube_Atl%C3%A9tico_Mineiro_logo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 24;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 24;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(24, 'Everson', 'GOL', 77),
(24, 'Gabriel Delfim', 'GOL', 72),
(24, 'Natanael', 'LD', 73),
(24, 'Renan Lodi', 'LE', 77),
(24, 'Lyanco', 'ZAG', 75),
(24, 'Ruan', 'ZAG', 72),
(24, 'Angelo Preciado', 'LD', 74),
(24, 'Fred', 'MC', 75),
(24, 'Gustavo Scarpa', 'MAT', 78),
(24, 'Victor Hugo', 'MC', 74),
(24, 'Alexsander', 'VOL', 74),
(24, 'Kevin Castaño', 'VOL', 75),
(24, 'Mateo Cassierra', 'ATA', 75),
(24, 'Tomás Cuello', 'PE', 75),
(24, 'Alan Minda', 'PD', 74),
(24, 'Thiago Borbas', 'ATA', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 24 AND nome = 'Renan Lodi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 24 AND nome = 'Lyanco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 24 AND nome = 'Angelo Preciado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 24 AND nome = 'Fred';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 24 AND nome = 'Fred';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 24 AND nome = 'Gustavo Scarpa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 24 AND nome = 'Gustavo Scarpa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 24 AND nome = 'Victor Hugo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 24 AND nome = 'Victor Hugo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 24 AND nome = 'Alexsander';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 24 AND nome = 'Kevin Castaño';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 24 AND nome = 'Mateo Cassierra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 24 AND nome = 'Mateo Cassierra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 24 AND nome = 'Tomás Cuello';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 24 AND nome = 'Tomás Cuello';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 24 AND nome = 'Alan Minda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 24 AND nome = 'Alan Minda';

-- ---- Bahia (Clube, Brasil) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(25, 'Bahia', 'https://upload.wikimedia.org/wikipedia/commons/2/2c/Esporte_Clube_Bahia_logo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0055A4' WHERE id_time_real = 25;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 25;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(25, 'Guido Herrera', 'GOL', 74),
(25, 'Ronaldo', 'GOL', 73),
(25, 'Román Gómez', 'LD', 72),
(25, 'Luciano Juba', 'LE', 77),
(25, 'Kanu', 'ZAG', 73),
(25, 'David Duarte', 'ZAG', 74),
(25, 'Marco Moreno', 'ZAG', 70),
(25, 'Jean Lucas', 'MC', 77),
(25, 'Nicolás Acevedo', 'VOL', 76),
(25, 'Rodrigo Nestor', 'MC', 76),
(25, 'Caio Alexandre', 'VOL', 76),
(25, 'Erick', 'VOL', 74),
(25, 'Alejo Veliz', 'ATA', 73),
(25, 'Erick Pulga', 'PE', 76),
(25, 'Cristian Olivera', 'PD', 73),
(25, 'Willian José', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 25 AND nome = 'Luciano Juba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 25 AND nome = 'Marco Moreno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 25 AND nome = 'Jean Lucas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 25 AND nome = 'Jean Lucas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 25 AND nome = 'Nicolás Acevedo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 25 AND nome = 'Rodrigo Nestor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 25 AND nome = 'Rodrigo Nestor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 25 AND nome = 'Caio Alexandre';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 25 AND nome = 'Erick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 25 AND nome = 'Erick Pulga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 25 AND nome = 'Cristian Olivera';

-- ---- Botafogo (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(26, 'Botafogo', 'https://upload.wikimedia.org/wikipedia/commons/5/52/Botafogo_de_Futebol_e_Regatas_logo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 26;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 26;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(26, 'Gabriel Batista', 'GOL', 73),
(26, 'Warleson', 'GOL', 72),
(26, 'Vitinho', 'LD', 76),
(26, 'Alex Telles', 'LE', 77),
(26, 'Arthur Chaves', 'ZAG', 74),
(26, 'Nahuel Ferraresi', 'ZAG', 75),
(26, 'Mateo Ponte', 'LD', 72),
(26, 'Danilo', 'MC', 78),
(26, 'Cristian Medina', 'MC', 76),
(26, 'Allan', 'VOL', 74),
(26, 'Domingos Andrade', 'VOL', 70),
(26, 'Huguinho', 'VOL', 69),
(26, 'Arthur Cabral', 'ATA', 76),
(26, 'Júnior Santos', 'PD', 76),
(26, 'Hakim Ziyech', 'PD', 77),
(26, 'Álvaro Montoro', 'PE', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 26 AND nome = 'Vitinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 26 AND nome = 'Vitinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 26 AND nome = 'Alex Telles';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 26 AND nome = 'Nahuel Ferraresi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 26 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 26 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 26 AND nome = 'Cristian Medina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 26 AND nome = 'Allan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 26 AND nome = 'Domingos Andrade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 26 AND nome = 'Júnior Santos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 26 AND nome = 'Júnior Santos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 26 AND nome = 'Hakim Ziyech';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 26 AND nome = 'Álvaro Montoro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 26 AND nome = 'Álvaro Montoro';

-- ---- Coritiba (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(27, 'Coritiba', 'https://upload.wikimedia.org/wikipedia/commons/b/bd/Coritiba_Foot_Ball_Club_logo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#00703C' WHERE id_time_real = 27;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 27;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(27, 'Pedro Morisco', 'GOL', 72),
(27, 'Pedro Rangel', 'GOL', 69),
(27, 'Fabricio Bustos', 'LD', 72),
(27, 'Felipe Jonatan', 'LE', 72),
(27, 'Jacy', 'ZAG', 71),
(27, 'Tiago Cóser', 'ZAG', 69),
(27, 'Tinga', 'LD', 70),
(27, 'Nicolás Fonseca', 'VOL', 71),
(27, 'Sebastián Gómez', 'MC', 72),
(27, 'Richard', 'VOL', 70),
(27, 'Josué', 'MAT', 72),
(27, 'Gustavo', 'MAT', 67),
(27, 'Pedro Rocha', 'ATA', 72),
(27, 'Breno Lopes', 'PE', 73),
(27, 'Joaquín Lavega', 'PE', 70),
(27, 'Lucas Ronier', 'PD', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 27 AND nome = 'Jacy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 27 AND nome = 'Tinga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 27 AND nome = 'Nicolás Fonseca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 27 AND nome = 'Sebastián Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 27 AND nome = 'Sebastián Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 27 AND nome = 'Richard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 27 AND nome = 'Richard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 27 AND nome = 'Josué';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 27 AND nome = 'Josué';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 27 AND nome = 'Gustavo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 27 AND nome = 'Gustavo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 27 AND nome = 'Pedro Rocha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 27 AND nome = 'Breno Lopes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 27 AND nome = 'Breno Lopes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 27 AND nome = 'Joaquín Lavega';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 27 AND nome = 'Joaquín Lavega';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 27 AND nome = 'Lucas Ronier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 27 AND nome = 'Lucas Ronier';

-- ---- Vitória (Clube, Brasil) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(28, 'Vitória', 'https://upload.wikimedia.org/wikipedia/commons/1/15/Esporte_Clube_Vit%C3%B3ria_%282024%29.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#D50000' WHERE id_time_real = 28;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 28;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(28, 'Lucas Arcanjo', 'GOL', 75),
(28, 'Fintelman', 'GOL', 64),
(28, 'Nathan Mendes', 'LD', 69),
(28, 'Luan Cândido', 'LE', 71),
(28, 'Emanuel Brítez', 'ZAG', 70),
(28, 'Riccieli', 'ZAG', 70),
(28, 'Ramon', 'LE', 69),
(28, 'Walace', 'VOL', 73),
(28, 'Matheuzinho', 'MAT', 73),
(28, 'Tomás Pochettino', 'MAT', 72),
(28, 'Emmanuel Martínez', 'MAT', 70),
(28, 'Baralhas', 'VOL', 71),
(28, 'Renato Kayzer', 'ATA', 72),
(28, 'Renê', 'PE', 72),
(28, 'Erick', 'PD', 72),
(28, 'Diego Tarzia', 'PE', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 28 AND nome = 'Luan Cândido';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 28 AND nome = 'Emanuel Brítez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 28 AND nome = 'Riccieli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 28 AND nome = 'Matheuzinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 28 AND nome = 'Matheuzinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 28 AND nome = 'Tomás Pochettino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 28 AND nome = 'Tomás Pochettino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 28 AND nome = 'Emmanuel Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 28 AND nome = 'Baralhas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 28 AND nome = 'Renato Kayzer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 28 AND nome = 'Renê';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 28 AND nome = 'Renê';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 28 AND nome = 'Erick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 28 AND nome = 'Erick';

-- ---- Mirassol (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(29, 'Mirassol', 'https://upload.wikimedia.org/wikipedia/commons/f/fd/Mirassol_Futebol_Clube_logo_%283_stars%29.png', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD100' WHERE id_time_real = 29;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 29;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(29, 'Walter', 'GOL', 72),
(29, 'Alex Muralha', 'GOL', 68),
(29, 'Igor Formiga', 'LD', 72),
(29, 'Reinaldo', 'LE', 73),
(29, 'Willian Machado', 'ZAG', 71),
(29, 'João Victor', 'ZAG', 70),
(29, 'Lucas Oliveira', 'ZAG', 69),
(29, 'Denilson', 'MC', 71),
(29, 'Neto Moura', 'VOL', 72),
(29, 'Eduardo', 'MAT', 72),
(29, 'Aldo Filho', 'MC', 70),
(29, 'Shaylon', 'MAT', 70),
(29, 'André Luis', 'ATA', 71),
(29, 'Alesson', 'PE', 72),
(29, 'Negueba', 'PD', 72),
(29, 'Edson Carioca', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 29 AND nome = 'Igor Formiga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 29 AND nome = 'Reinaldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 29 AND nome = 'Willian Machado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 29 AND nome = 'Lucas Oliveira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 29 AND nome = 'Denilson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 29 AND nome = 'Neto Moura';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 29 AND nome = 'Eduardo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 29 AND nome = 'Eduardo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 29 AND nome = 'Aldo Filho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 29 AND nome = 'Shaylon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 29 AND nome = 'Shaylon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 29 AND nome = 'André Luis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 29 AND nome = 'Alesson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 29 AND nome = 'Negueba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 29 AND nome = 'Negueba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 29 AND nome = 'Edson Carioca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 29 AND nome = 'Edson Carioca';

-- ---- Vasco da Gama (Clube, Brasil) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(30, 'Vasco da Gama', 'https://upload.wikimedia.org/wikipedia/pt/8/8b/EscudoDoVascoDaGama.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 30;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 30;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(30, 'Léo Jardim', 'GOL', 77),
(30, 'Daniel Fuzato', 'GOL', 70),
(30, 'Paulo Henrique', 'LD', 74),
(30, 'Cuiabano', 'LE', 73),
(30, 'Robert Renan', 'ZAG', 74),
(30, 'Carlos Cuesta', 'ZAG', 74),
(30, 'Gabriel Pereira', 'ZAG', 72),
(30, 'Santiago Sosa', 'VOL', 74),
(30, 'Alan Lescano', 'MAT', 73),
(30, 'Cauan Barros', 'VOL', 72),
(30, 'Johan Rojas', 'MAT', 73),
(30, 'Thiago Mendes', 'VOL', 74),
(30, 'Facundo Colidio', 'ATA', 72),
(30, 'Andrés Gómez', 'PE', 75),
(30, 'Nuno Moreira', 'PD', 75),
(30, 'Bruno Duarte', 'ATA', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 30 AND nome = 'Paulo Henrique';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 30 AND nome = 'Cuiabano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 30 AND nome = 'Robert Renan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 30 AND nome = 'Carlos Cuesta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 30 AND nome = 'Carlos Cuesta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 30 AND nome = 'Santiago Sosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 30 AND nome = 'Santiago Sosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 30 AND nome = 'Alan Lescano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 30 AND nome = 'Alan Lescano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 30 AND nome = 'Cauan Barros';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 30 AND nome = 'Johan Rojas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 30 AND nome = 'Johan Rojas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 30 AND nome = 'Thiago Mendes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 30 AND nome = 'Thiago Mendes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 30 AND nome = 'Facundo Colidio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 30 AND nome = 'Facundo Colidio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 30 AND nome = 'Andrés Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 30 AND nome = 'Nuno Moreira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 30 AND nome = 'Nuno Moreira';

-- ---- Internacional (Clube, Brasil) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(31, 'Internacional', 'https://upload.wikimedia.org/wikipedia/commons/c/c5/Sport_Club_Internacional_logo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#E30613' WHERE id_time_real = 31;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 31;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(31, 'Sergio Rochet', 'GOL', 77),
(31, 'Anthoni', 'GOL', 72),
(31, 'Bruno Gomes', 'LD', 73),
(31, 'Alexandro Bernabei', 'LE', 75),
(31, 'Guillermo Maripán', 'ZAG', 76),
(31, 'Victor Gabriel', 'ZAG', 72),
(31, 'Matheus Bahia', 'LE', 70),
(31, 'Alan Patrick', 'MAT', 79),
(31, 'Rodrigo Villagra', 'VOL', 74),
(31, 'Ronaldo', 'VOL', 73),
(31, 'Thiago Maia', 'VOL', 74),
(31, 'Calebe', 'MAT', 70),
(31, 'Alerrandro', 'ATA', 72),
(31, 'Johan Carbonero', 'PE', 75),
(31, 'Vitinho', 'PE', 74),
(31, 'Kayky', 'PD', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 31 AND nome = 'Alexandro Bernabei';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 31 AND nome = 'Alan Patrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 31 AND nome = 'Alan Patrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 31 AND nome = 'Rodrigo Villagra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 31 AND nome = 'Ronaldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 31 AND nome = 'Thiago Maia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 31 AND nome = 'Calebe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 31 AND nome = 'Calebe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 31 AND nome = 'Johan Carbonero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 31 AND nome = 'Vitinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 31 AND nome = 'Vitinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 31 AND nome = 'Kayky';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 31 AND nome = 'Kayky';

-- ---- Grêmio (Clube, Brasil) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(32, 'Grêmio', 'https://upload.wikimedia.org/wikipedia/commons/0/08/Gremio_logo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-4-3', cor_principal = '#0D80BF' WHERE id_time_real = 32;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 32;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(32, 'Weverton', 'GOL', 76),
(32, 'Gabriel Grando', 'GOL', 71),
(32, 'Diego Caito', 'LD', 70),
(32, 'Marlon', 'LE', 73),
(32, 'Gustavo Martins', 'ZAG', 73),
(32, 'Fabián Balbuena', 'ZAG', 74),
(32, 'Wagner Leonardo', 'ZAG', 73),
(32, 'Juan Nardoni', 'MC', 74),
(32, 'Erick Noriega', 'VOL', 73),
(32, 'Mathías Villasanti', 'VOL', 75),
(32, 'Danilo Barbosa', 'VOL', 72),
(32, 'Filip Krovinovic', 'VOL', 71),
(32, 'Carlos Vinícius', 'ATA', 75),
(32, 'Francis Amuzu', 'PE', 74),
(32, 'Tetê', 'PD', 74),
(32, 'Cristian Pavón', 'PD', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 32 AND nome = 'Juan Nardoni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 32 AND nome = 'Erick Noriega';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 32 AND nome = 'Erick Noriega';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 32 AND nome = 'Mathías Villasanti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 32 AND nome = 'Danilo Barbosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 32 AND nome = 'Danilo Barbosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 32 AND nome = 'Filip Krovinovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 32 AND nome = 'Francis Amuzu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 32 AND nome = 'Tetê';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 32 AND nome = 'Tetê';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 32 AND nome = 'Cristian Pavón';

-- ---- Remo (Clube, Brasil) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(33, 'Remo', 'https://upload.wikimedia.org/wikipedia/commons/7/70/Clube_do_Remo.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#002D72' WHERE id_time_real = 33;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 33;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(33, 'Ivan', 'GOL', 69),
(33, 'Marcelo Rangel', 'GOL', 66),
(33, 'João Lucas', 'LD', 68),
(33, 'Marlon', 'LE', 68),
(33, 'Zé Ivaldo', 'ZAG', 70),
(33, 'Marllon', 'ZAG', 69),
(33, 'Tchamba', 'ZAG', 69),
(33, 'Leonel Picco', 'VOL', 71),
(33, 'Vitor Bueno', 'MAT', 71),
(33, 'Zé Welison', 'VOL', 70),
(33, 'Patrick', 'MC', 70),
(33, 'David Braga', 'VOL', 67),
(33, 'Gabriel Taliari', 'ATA', 69),
(33, 'Antonio Galeano', 'PD', 70),
(33, 'Yago Pikachu', 'PD', 71),
(33, 'Jajá', 'PE', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 33 AND nome = 'Leonel Picco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 33 AND nome = 'Leonel Picco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 33 AND nome = 'Vitor Bueno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 33 AND nome = 'Vitor Bueno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 33 AND nome = 'Zé Welison';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 33 AND nome = 'Patrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 33 AND nome = 'Patrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 33 AND nome = 'David Braga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 33 AND nome = 'Antonio Galeano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 33 AND nome = 'Jajá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 33 AND nome = 'Jajá';

-- ---- Chapecoense (Clube, Brasil) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(34, 'Chapecoense', 'https://upload.wikimedia.org/wikipedia/commons/4/4e/Logo_Associa%C3%A7%C3%A3o_Chapecoense_de_Futebol.svg', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#00A651' WHERE id_time_real = 34;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Brasileirão') WHERE id_time_real = 34;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(34, 'Anderson', 'GOL', 68),
(34, 'Rafael Santos', 'GOL', 66),
(34, 'Dudu', 'LD', 67),
(34, 'Bruno Pacheco', 'LE', 68),
(34, 'Doma', 'ZAG', 69),
(34, 'Rafael Thyere', 'ZAG', 68),
(34, 'João Paulo', 'ZAG', 67),
(34, 'Carvalheira', 'VOL', 70),
(34, 'Camilo', 'VOL', 70),
(34, 'Yago Felipe', 'MC', 70),
(34, 'Robert Santos', 'MAT', 68),
(34, 'Max', 'MAT', 66),
(34, 'Franco Rossi', 'ATA', 69),
(34, 'Dylan Borrero', 'PE', 69),
(34, 'Marcinho', 'PD', 68),
(34, 'Kevin Ramírez', 'PE', 68);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 34 AND nome = 'Camilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 34 AND nome = 'Yago Felipe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 34 AND nome = 'Yago Felipe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 34 AND nome = 'Robert Santos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 34 AND nome = 'Robert Santos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 34 AND nome = 'Max';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 34 AND nome = 'Franco Rossi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 34 AND nome = 'Dylan Borrero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 34 AND nome = 'Dylan Borrero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 34 AND nome = 'Marcinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 34 AND nome = 'Marcinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 34 AND nome = 'Kevin Ramírez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 34 AND nome = 'Kevin Ramírez';

-- ---- Chelsea (Clube, Inglaterra) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(35, 'Chelsea', 'https://upload.wikimedia.org/wikipedia/en/c/cc/Chelsea_FC.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#034694' WHERE id_time_real = 35;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 35;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(35, 'Emiliano Martínez', 'GOL', 85),
(35, 'Mike Penders', 'GOL', 73),
(35, 'Reece James', 'LD', 84),
(35, 'Jorrel Hato', 'LE', 77),
(35, 'Maxence Lacroix', 'ZAG', 81),
(35, 'Levi Colwill', 'ZAG', 82),
(35, 'Wesley Fofana', 'ZAG', 79),
(35, 'Moisés Caicedo', 'VOL', 87),
(35, 'Cole Palmer', 'MAT', 86),
(35, 'Morgan Rogers', 'MAT', 84),
(35, 'Roméo Lavia', 'VOL', 78),
(35, 'Valentín Barco', 'MC', 76),
(35, 'João Pedro', 'ATA', 83),
(35, 'Estêvão', 'PD', 82),
(35, 'Pedro Neto', 'PD', 81),
(35, 'Jamie Gittens', 'PE', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 35 AND nome = 'Reece James';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 35 AND nome = 'Jorrel Hato';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 35 AND nome = 'Levi Colwill';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 35 AND nome = 'Wesley Fofana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 35 AND nome = 'Moisés Caicedo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 35 AND nome = 'Cole Palmer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 35 AND nome = 'Cole Palmer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 35 AND nome = 'Morgan Rogers';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 35 AND nome = 'Morgan Rogers';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 35 AND nome = 'Roméo Lavia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 35 AND nome = 'João Pedro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 35 AND nome = 'Estêvão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 35 AND nome = 'Pedro Neto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 35 AND nome = 'Jamie Gittens';

-- ---- Liverpool (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(36, 'Liverpool', 'https://upload.wikimedia.org/wikipedia/en/0/0c/Liverpool_FC.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C8102E' WHERE id_time_real = 36;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 36;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(36, 'Alisson', 'GOL', 87),
(36, 'Giorgi Mamardashvili', 'GOL', 81),
(36, 'Jeremie Frimpong', 'LD', 82),
(36, 'Milos Kerkez', 'LE', 80),
(36, 'Virgil van Dijk', 'ZAG', 88),
(36, 'Jérémy Jacquet', 'ZAG', 79),
(36, 'Ronald Araújo', 'ZAG', 82),
(36, 'Ryan Gravenberch', 'VOL', 85),
(36, 'Alexis Mac Allister', 'MC', 86),
(36, 'Dominik Szoboszlai', 'MAT', 86),
(36, 'Florian Wirtz', 'MAT', 87),
(36, 'Wataru Endo', 'VOL', 76),
(36, 'Alexander Isak', 'ATA', 87),
(36, 'Hugo Ekitiké', 'ATA', 84),
(36, 'Bradley Barcola', 'PE', 83),
(36, 'Cody Gakpo', 'PE', 82);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 36 AND nome = 'Jeremie Frimpong';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 36 AND nome = 'Milos Kerkez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 36 AND nome = 'Ronald Araújo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 36 AND nome = 'Ryan Gravenberch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 36 AND nome = 'Alexis Mac Allister';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 36 AND nome = 'Alexis Mac Allister';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 36 AND nome = 'Dominik Szoboszlai';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 36 AND nome = 'Florian Wirtz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 36 AND nome = 'Florian Wirtz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 36 AND nome = 'Wataru Endo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 36 AND nome = 'Wataru Endo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 36 AND nome = 'Bradley Barcola';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 36 AND nome = 'Bradley Barcola';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 36 AND nome = 'Cody Gakpo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 36 AND nome = 'Cody Gakpo';

-- ---- Manchester United (Clube, Inglaterra) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(37, 'Manchester United', 'https://upload.wikimedia.org/wikipedia/en/7/7a/Manchester_United_FC_crest.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#DA291C' WHERE id_time_real = 37;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 37;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(37, 'Senne Lammens', 'GOL', 79),
(37, 'Karl Darlow', 'GOL', 70),
(37, 'Diogo Dalot', 'LD', 80),
(37, 'Luke Shaw', 'LE', 78),
(37, 'Lisandro Martínez', 'ZAG', 83),
(37, 'Leny Yoro', 'ZAG', 79),
(37, 'Matthijs de Ligt', 'ZAG', 81),
(37, 'Bruno Fernandes', 'MAT', 86),
(37, 'Kobbie Mainoo', 'MC', 80),
(37, 'Carlos Baleba', 'VOL', 81),
(37, 'Youri Tielemans', 'MC', 81),
(37, 'Andrey Santos', 'VOL', 78),
(37, 'Matheus Cunha', 'ATA', 83),
(37, 'Benjamin Šeško', 'ATA', 81),
(37, 'Bryan Mbeumo', 'PD', 84),
(37, 'Marcus Rashford', 'PE', 82);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 37 AND nome = 'Diogo Dalot';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 37 AND nome = 'Diogo Dalot';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 37 AND nome = 'Luke Shaw';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 37 AND nome = 'Luke Shaw';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 37 AND nome = 'Lisandro Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 37 AND nome = 'Lisandro Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 37 AND nome = 'Bruno Fernandes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 37 AND nome = 'Bruno Fernandes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 37 AND nome = 'Kobbie Mainoo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 37 AND nome = 'Kobbie Mainoo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 37 AND nome = 'Carlos Baleba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 37 AND nome = 'Youri Tielemans';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 37 AND nome = 'Youri Tielemans';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 37 AND nome = 'Andrey Santos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 37 AND nome = 'Matheus Cunha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 37 AND nome = 'Bryan Mbeumo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 37 AND nome = 'Marcus Rashford';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 37 AND nome = 'Marcus Rashford';

-- ---- Tottenham (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(38, 'Tottenham', 'https://upload.wikimedia.org/wikipedia/en/b/b4/Tottenham_Hotspur.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 38;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 38;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(38, 'Antonín Kinský', 'GOL', 76),
(38, 'Martin Dúbravka', 'GOL', 74),
(38, 'Pedro Porro', 'LD', 82),
(38, 'Destiny Udogie', 'LE', 79),
(38, 'Micky van de Ven', 'ZAG', 82),
(38, 'Jan Paul van Hecke', 'ZAG', 81),
(38, 'Marcos Senesi', 'ZAG', 79),
(38, 'Sandro Tonali', 'VOL', 85),
(38, 'Xavi Simons', 'MAT', 82),
(38, 'James Maddison', 'MAT', 81),
(38, 'Conor Gallagher', 'MC', 80),
(38, 'Mateus Fernandes', 'MC', 79),
(38, 'Omar Marmoush', 'ATA', 81),
(38, 'Mohammed Kudus', 'PD', 82),
(38, 'Sávio', 'PE', 80),
(38, 'Dominic Solanke', 'ATA', 79);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 38 AND nome = 'Pedro Porro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 38 AND nome = 'Destiny Udogie';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 38 AND nome = 'Micky van de Ven';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 38 AND nome = 'Sandro Tonali';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 38 AND nome = 'Xavi Simons';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 38 AND nome = 'Xavi Simons';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 38 AND nome = 'James Maddison';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 38 AND nome = 'Conor Gallagher';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 38 AND nome = 'Conor Gallagher';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 38 AND nome = 'Mateus Fernandes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 38 AND nome = 'Mateus Fernandes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 38 AND nome = 'Omar Marmoush';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 38 AND nome = 'Mohammed Kudus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 38 AND nome = 'Mohammed Kudus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 38 AND nome = 'Sávio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 38 AND nome = 'Sávio';

-- ---- Newcastle (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(39, 'Newcastle', 'https://upload.wikimedia.org/wikipedia/en/8/87/Newcastle_United_FC_2026_crest.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 39;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 39;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(39, 'Nick Pope', 'GOL', 82),
(39, 'Lukas Hornicek', 'GOL', 73),
(39, 'Tino Livramento', 'LD', 80),
(39, 'Lewis Hall', 'LE', 80),
(39, 'Malick Thiaw', 'ZAG', 81),
(39, 'Sven Botman', 'ZAG', 80),
(39, 'Dan Burn', 'ZAG', 78),
(39, 'Joelinton', 'MC', 81),
(39, 'Nico González', 'VOL', 79),
(39, 'Jacob Ramsey', 'MC', 78),
(39, 'Lewis Miley', 'MC', 77),
(39, 'Joe Willock', 'MC', 76),
(39, 'Yoane Wissa', 'ATA', 80),
(39, 'Anthony Elanga', 'PD', 80),
(39, 'Harvey Barnes', 'PE', 79),
(39, 'Matias Fernandez-Pardo', 'ATA', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 39 AND nome = 'Tino Livramento';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 39 AND nome = 'Tino Livramento';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 39 AND nome = 'Lewis Hall';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 39 AND nome = 'Malick Thiaw';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 39 AND nome = 'Dan Burn';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 39 AND nome = 'Joelinton';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 39 AND nome = 'Nico González';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 39 AND nome = 'Jacob Ramsey';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 39 AND nome = 'Lewis Miley';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 39 AND nome = 'Joe Willock';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 39 AND nome = 'Yoane Wissa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 39 AND nome = 'Yoane Wissa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 39 AND nome = 'Anthony Elanga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 39 AND nome = 'Anthony Elanga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 39 AND nome = 'Harvey Barnes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 39 AND nome = 'Matias Fernandez-Pardo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 39 AND nome = 'Matias Fernandez-Pardo';

-- ---- Brighton (Clube, Inglaterra) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(40, 'Brighton', 'https://upload.wikimedia.org/wikipedia/en/d/d0/Brighton_and_Hove_Albion_FC_crest.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0057B8' WHERE id_time_real = 40;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 40;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(40, 'Bart Verbruggen', 'GOL', 80),
(40, 'Jason Steele', 'GOL', 70),
(40, 'Mats Wieffer', 'LD', 78),
(40, 'Ferdi Kadıoğlu', 'LE', 80),
(40, 'Lewis Dunk', 'ZAG', 78),
(40, 'Luka Vuskovic', 'ZAG', 78),
(40, 'Pascal Struijk', 'ZAG', 77),
(40, 'Yasin Ayari', 'MC', 79),
(40, 'Diego Gómez', 'MC', 78),
(40, 'Pascal Groß', 'MC', 78),
(40, 'Jack Hinshelwood', 'VOL', 77),
(40, 'Matt O''Riley', 'MC', 77),
(40, 'Georginio Rutter', 'ATA', 79),
(40, 'Yankuba Minteh', 'PD', 80),
(40, 'Kaoru Mitoma', 'PE', 80),
(40, 'Charalampos Kostoulas', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 40 AND nome = 'Ferdi Kadıoğlu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 40 AND nome = 'Pascal Struijk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 40 AND nome = 'Pascal Struijk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 40 AND nome = 'Yasin Ayari';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 40 AND nome = 'Yasin Ayari';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 40 AND nome = 'Diego Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 40 AND nome = 'Pascal Groß';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 40 AND nome = 'Pascal Groß';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 40 AND nome = 'Matt O''Riley';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 40 AND nome = 'Matt O''Riley';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 40 AND nome = 'Georginio Rutter';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 40 AND nome = 'Yankuba Minteh';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 40 AND nome = 'Charalampos Kostoulas';

-- ---- Brentford (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(41, 'Brentford', 'https://upload.wikimedia.org/wikipedia/en/2/2a/Brentford_FC_crest.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E30613' WHERE id_time_real = 41;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 41;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(41, 'Caoimhín Kelleher', 'GOL', 82),
(41, 'Hákon Valdimarsson', 'GOL', 72),
(41, 'Michael Kayode', 'LD', 78),
(41, 'Keane Lewis-Potter', 'LE', 77),
(41, 'Nathan Collins', 'ZAG', 79),
(41, 'Sepp van den Berg', 'ZAG', 79),
(41, 'Kristoffer Ajer', 'ZAG', 77),
(41, 'Mikkel Damsgaard', 'MAT', 79),
(41, 'Mamadou Sangaré', 'MC', 78),
(41, 'Vitaly Janelt', 'VOL', 77),
(41, 'Mathias Jensen', 'MC', 77),
(41, 'Yegor Yarmolyuk', 'MC', 76),
(41, 'Igor Thiago', 'ATA', 81),
(41, 'Kevin Schade', 'PE', 79),
(41, 'Dango Ouattara', 'PD', 79),
(41, 'Jaidon Anthony', 'PE', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 41 AND nome = 'Michael Kayode';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 41 AND nome = 'Michael Kayode';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 41 AND nome = 'Keane Lewis-Potter';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 41 AND nome = 'Sepp van den Berg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 41 AND nome = 'Kristoffer Ajer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 41 AND nome = 'Kristoffer Ajer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 41 AND nome = 'Mikkel Damsgaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 41 AND nome = 'Mikkel Damsgaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 41 AND nome = 'Mamadou Sangaré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 41 AND nome = 'Vitaly Janelt';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 41 AND nome = 'Yegor Yarmolyuk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 41 AND nome = 'Yegor Yarmolyuk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 41 AND nome = 'Kevin Schade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 41 AND nome = 'Kevin Schade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 41 AND nome = 'Dango Ouattara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 41 AND nome = 'Dango Ouattara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 41 AND nome = 'Jaidon Anthony';

-- ---- Aston Villa (Clube, Inglaterra) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(42, 'Aston Villa', 'https://upload.wikimedia.org/wikipedia/en/9/9a/Aston_Villa_FC_new_crest.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#670E36' WHERE id_time_real = 42;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 42;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(42, 'Zion Suzuki', 'GOL', 77),
(42, 'Marco Bizot', 'GOL', 76),
(42, 'Matty Cash', 'LD', 79),
(42, 'Ian Maatsen', 'LE', 79),
(42, 'Pau Torres', 'ZAG', 81),
(42, 'Victor Lindelöf', 'ZAG', 78),
(42, 'Taylor Harwood-Bellis', 'ZAG', 77),
(42, 'Boubacar Kamara', 'VOL', 82),
(42, 'Amadou Onana', 'VOL', 81),
(42, 'João Gomes', 'MC', 81),
(42, 'Leon Goretzka', 'MC', 81),
(42, 'Johan Manzambi', 'MAT', 77),
(42, 'Nicolas Jackson', 'ATA', 80),
(42, 'John McGinn', 'PD', 80),
(42, 'Alejandro Garnacho', 'PE', 79),
(42, 'Tammy Abraham', 'ATA', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 42 AND nome = 'Matty Cash';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 42 AND nome = 'Ian Maatsen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 42 AND nome = 'Victor Lindelöf';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 42 AND nome = 'Victor Lindelöf';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 42 AND nome = 'Taylor Harwood-Bellis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 42 AND nome = 'Boubacar Kamara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 42 AND nome = 'Boubacar Kamara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 42 AND nome = 'Amadou Onana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 42 AND nome = 'João Gomes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 42 AND nome = 'Leon Goretzka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 42 AND nome = 'Leon Goretzka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 42 AND nome = 'Johan Manzambi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 42 AND nome = 'Johan Manzambi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 42 AND nome = 'Nicolas Jackson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 42 AND nome = 'Nicolas Jackson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 42 AND nome = 'John McGinn';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 42 AND nome = 'Alejandro Garnacho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 42 AND nome = 'Alejandro Garnacho';

-- ---- Bournemouth (Clube, Inglaterra) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(43, 'Bournemouth', 'https://upload.wikimedia.org/wikipedia/en/e/e5/AFC_Bournemouth_%282013%29.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#B50E12' WHERE id_time_real = 43;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 43;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(43, 'Michele Di Gregorio', 'GOL', 80),
(43, 'Djordje Petrović', 'GOL', 79),
(43, 'Juanlu Sánchez', 'LD', 76),
(43, 'Adrien Truffert', 'LE', 78),
(43, 'António Silva', 'ZAG', 79),
(43, 'James Hill', 'ZAG', 76),
(43, 'Bafodé Diakité', 'ZAG', 77),
(43, 'Tyler Adams', 'VOL', 80),
(43, 'Alex Scott', 'MC', 79),
(43, 'Marcus Tavernier', 'MAT', 79),
(43, 'Justin Kluivert', 'MAT', 79),
(43, 'Ryan Christie', 'MC', 77),
(43, 'Evanilson', 'ATA', 79),
(43, 'Junior Kroupi', 'ATA', 77),
(43, 'Rayan', 'PD', 77),
(43, 'Amine Adli', 'PE', 79);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 43 AND nome = 'Juanlu Sánchez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 43 AND nome = 'Adrien Truffert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 43 AND nome = 'James Hill';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 43 AND nome = 'Bafodé Diakité';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 43 AND nome = 'Bafodé Diakité';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 43 AND nome = 'Alex Scott';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 43 AND nome = 'Marcus Tavernier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 43 AND nome = 'Marcus Tavernier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 43 AND nome = 'Justin Kluivert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 43 AND nome = 'Justin Kluivert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 43 AND nome = 'Ryan Christie';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 43 AND nome = 'Junior Kroupi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 43 AND nome = 'Junior Kroupi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 43 AND nome = 'Rayan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 43 AND nome = 'Rayan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 43 AND nome = 'Amine Adli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 43 AND nome = 'Amine Adli';

-- ---- Crystal Palace (Clube, Inglaterra) -----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(44, 'Crystal Palace', 'https://upload.wikimedia.org/wikipedia/en/a/a2/Crystal_Palace_FC_logo_%282022%29.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1B458F' WHERE id_time_real = 44;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 44;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(44, 'Dean Henderson', 'GOL', 82),
(44, 'Walter Benítez', 'GOL', 77),
(44, 'Óscar Mingueza', 'LD', 78),
(44, 'Tyrick Mitchell', 'LE', 79),
(44, 'Chris Richards', 'ZAG', 79),
(44, 'Axel Disasi', 'ZAG', 78),
(44, 'Jaydee Canvot', 'ZAG', 75),
(44, 'Adam Wharton', 'VOL', 81),
(44, 'Daichi Kamada', 'MC', 79),
(44, 'Quinten Timber', 'MC', 79),
(44, 'Jefferson Lerma', 'VOL', 78),
(44, 'Cheick Doucouré', 'VOL', 77),
(44, 'Jean-Philippe Mateta', 'ATA', 81),
(44, 'Jørgen Strand Larsen', 'ATA', 79),
(44, 'Ismaïla Sarr', 'PD', 81),
(44, 'Yéremy Pino', 'PE', 80);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 44 AND nome = 'Óscar Mingueza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 44 AND nome = 'Óscar Mingueza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 44 AND nome = 'Tyrick Mitchell';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 44 AND nome = 'Chris Richards';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 44 AND nome = 'Axel Disasi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 44 AND nome = 'Jaydee Canvot';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 44 AND nome = 'Adam Wharton';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 44 AND nome = 'Daichi Kamada';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 44 AND nome = 'Quinten Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 44 AND nome = 'Quinten Timber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 44 AND nome = 'Jefferson Lerma';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 44 AND nome = 'Jefferson Lerma';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 44 AND nome = 'Cheick Doucouré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 44 AND nome = 'Ismaïla Sarr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 44 AND nome = 'Ismaïla Sarr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 44 AND nome = 'Yéremy Pino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 44 AND nome = 'Yéremy Pino';

-- ---- Nottingham Forest (Clube, Inglaterra) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(45, 'Nottingham Forest', 'https://upload.wikimedia.org/wikipedia/en/e/e5/Nottingham_Forest_F.C._logo.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#DD0000' WHERE id_time_real = 45;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 45;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(45, 'Matz Sels', 'GOL', 80),
(45, 'John Victor', 'GOL', 75),
(45, 'Daniel Muñoz', 'LD', 81),
(45, 'Neco Williams', 'LE', 79),
(45, 'Murillo', 'ZAG', 82),
(45, 'Nikola Milenković', 'ZAG', 81),
(45, 'Ousmane Diomande', 'ZAG', 79),
(45, 'Morgan Gibbs-White', 'MAT', 83),
(45, 'Xaver Schlager', 'MC', 80),
(45, 'Ibrahim Sangaré', 'VOL', 79),
(45, 'Nicolás Domínguez', 'MC', 79),
(45, 'James McAtee', 'MAT', 77),
(45, 'Chris Wood', 'ATA', 79),
(45, 'Dan Ndoye', 'PD', 80),
(45, 'Callum Hudson-Odoi', 'PE', 79),
(45, 'Igor Jesus', 'ATA', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 45 AND nome = 'Daniel Muñoz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 45 AND nome = 'Daniel Muñoz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 45 AND nome = 'Neco Williams';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 45 AND nome = 'Nikola Milenković';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 45 AND nome = 'Morgan Gibbs-White';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 45 AND nome = 'Morgan Gibbs-White';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 45 AND nome = 'Xaver Schlager';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 45 AND nome = 'Xaver Schlager';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 45 AND nome = 'Ibrahim Sangaré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 45 AND nome = 'Ibrahim Sangaré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 45 AND nome = 'Nicolás Domínguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 45 AND nome = 'James McAtee';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 45 AND nome = 'James McAtee';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 45 AND nome = 'Dan Ndoye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 45 AND nome = 'Callum Hudson-Odoi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 45 AND nome = 'Callum Hudson-Odoi';

-- ---- Sunderland (Clube, Inglaterra) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(46, 'Sunderland', 'https://upload.wikimedia.org/wikipedia/en/7/77/Logo_Sunderland.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#EB172B' WHERE id_time_real = 46;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 46;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(46, 'Robin Roefs', 'GOL', 77),
(46, 'Melker Ellborg', 'GOL', 68),
(46, 'Nordi Mukiele', 'LD', 77),
(46, 'Reinildo Mandava', 'LE', 76),
(46, 'Kevin Danso', 'ZAG', 79),
(46, 'Dan Ballard', 'ZAG', 76),
(46, 'Omar Alderete', 'ZAG', 77),
(46, 'Granit Xhaka', 'VOL', 83),
(46, 'Habib Diarra', 'MC', 78),
(46, 'Enzo Le Fée', 'MC', 78),
(46, 'Noah Sadiki', 'MC', 77),
(46, 'Chris Rigg', 'MAT', 72),
(46, 'Brian Brobbey', 'ATA', 77),
(46, 'Wilson Isidor', 'ATA', 76),
(46, 'Malick Fofana', 'PE', 77),
(46, 'Chemsdine Talbi', 'PD', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 46 AND nome = 'Nordi Mukiele';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 46 AND nome = 'Nordi Mukiele';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 46 AND nome = 'Reinildo Mandava';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 46 AND nome = 'Reinildo Mandava';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 46 AND nome = 'Omar Alderete';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 46 AND nome = 'Granit Xhaka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 46 AND nome = 'Habib Diarra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 46 AND nome = 'Habib Diarra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 46 AND nome = 'Enzo Le Fée';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 46 AND nome = 'Noah Sadiki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 46 AND nome = 'Chris Rigg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 46 AND nome = 'Chris Rigg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 46 AND nome = 'Wilson Isidor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 46 AND nome = 'Wilson Isidor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 46 AND nome = 'Malick Fofana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 46 AND nome = 'Chemsdine Talbi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 46 AND nome = 'Chemsdine Talbi';

-- ---- Leeds United (Clube, Inglaterra) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(47, 'Leeds United', 'https://upload.wikimedia.org/wikipedia/en/5/54/Leeds_United_F.C._logo.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 47;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 47;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(47, 'James Trafford', 'GOL', 78),
(47, 'Michael Zetterer', 'GOL', 73),
(47, 'Jayden Bogle', 'LD', 76),
(47, 'Gabriel Gudmundsson', 'LE', 76),
(47, 'Jaka Bijol', 'ZAG', 78),
(47, 'Joe Rodon', 'ZAG', 77),
(47, 'Tarik Muharemović', 'ZAG', 76),
(47, 'Ethan Ampadu', 'VOL', 78),
(47, 'Anton Stach', 'VOL', 78),
(47, 'Ao Tanaka', 'MC', 77),
(47, 'Sean Longstaff', 'MC', 76),
(47, 'Brenden Aaronson', 'MAT', 76),
(47, 'Dominic Calvert-Lewin', 'ATA', 77),
(47, 'Harry Wilson', 'PD', 79),
(47, 'Noah Okafor', 'PE', 77),
(47, 'Daniel James', 'PD', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 47 AND nome = 'Jayden Bogle';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 47 AND nome = 'Gabriel Gudmundsson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 47 AND nome = 'Jaka Bijol';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 47 AND nome = 'Ethan Ampadu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 47 AND nome = 'Anton Stach';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 47 AND nome = 'Ao Tanaka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 47 AND nome = 'Ao Tanaka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 47 AND nome = 'Sean Longstaff';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 47 AND nome = 'Sean Longstaff';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 47 AND nome = 'Brenden Aaronson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 47 AND nome = 'Brenden Aaronson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 47 AND nome = 'Dominic Calvert-Lewin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 47 AND nome = 'Harry Wilson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 47 AND nome = 'Harry Wilson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 47 AND nome = 'Noah Okafor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 47 AND nome = 'Noah Okafor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 47 AND nome = 'Daniel James';

-- ---- Everton (Clube, Inglaterra) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(48, 'Everton', 'https://upload.wikimedia.org/wikipedia/en/7/7c/Everton_FC_logo.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#003399' WHERE id_time_real = 48;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 48;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(48, 'Jordan Pickford', 'GOL', 83),
(48, 'Mark Travers', 'GOL', 73),
(48, 'Jake O''Brien', 'LD', 77),
(48, 'Vitaliy Mykolenko', 'LE', 78),
(48, 'Jarrad Branthwaite', 'ZAG', 80),
(48, 'James Tarkowski', 'ZAG', 79),
(48, 'Michael Keane', 'ZAG', 76),
(48, 'James Garner', 'VOL', 79),
(48, 'Kiernan Dewsbury-Hall', 'MAT', 79),
(48, 'Christian Nørgaard', 'VOL', 77),
(48, 'Hayden Hackney', 'VOL', 76),
(48, 'Charly Alcaraz', 'MC', 75),
(48, 'Thierno Barry', 'ATA', 77),
(48, 'Jack Grealish', 'PE', 80),
(48, 'Brennan Johnson', 'PD', 78),
(48, 'Tyler Dibling', 'PD', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 48 AND nome = 'Jake O''Brien';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 48 AND nome = 'Vitaliy Mykolenko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 48 AND nome = 'Vitaliy Mykolenko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 48 AND nome = 'Jarrad Branthwaite';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 48 AND nome = 'James Garner';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 48 AND nome = 'Kiernan Dewsbury-Hall';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 48 AND nome = 'Christian Nørgaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 48 AND nome = 'Hayden Hackney';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 48 AND nome = 'Charly Alcaraz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 48 AND nome = 'Jack Grealish';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 48 AND nome = 'Brennan Johnson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 48 AND nome = 'Tyler Dibling';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 48 AND nome = 'Tyler Dibling';

-- ---- Fulham (Clube, Inglaterra) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(49, 'Fulham', 'https://upload.wikimedia.org/wikipedia/en/e/eb/Fulham_FC_%28shield%29.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 49;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 49;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(49, 'Bernd Leno', 'GOL', 81),
(49, 'Benjamin Lecomte', 'GOL', 72),
(49, 'Timothy Castagne', 'LD', 77),
(49, 'Antonee Robinson', 'LE', 80),
(49, 'Joachim Andersen', 'ZAG', 79),
(49, 'Calvin Bassey', 'ZAG', 78),
(49, 'David Affengruber', 'ZAG', 76),
(49, 'Sander Berge', 'VOL', 79),
(49, 'Alex Iwobi', 'VOL', 79),
(49, 'Hugo Larsson', 'MC', 77),
(49, 'Emile Smith Rowe', 'MAT', 77),
(49, 'Shea Charles', 'VOL', 75),
(49, 'Gonzalo García', 'ATA', 79),
(49, 'Rodrigo Muniz', 'ATA', 77),
(49, 'Oscar Bobb', 'PD', 76),
(49, 'Kevin', 'PE', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 49 AND nome = 'Timothy Castagne';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 49 AND nome = 'Timothy Castagne';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 49 AND nome = 'Antonee Robinson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 49 AND nome = 'Calvin Bassey';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 49 AND nome = 'David Affengruber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 49 AND nome = 'Sander Berge';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 49 AND nome = 'Hugo Larsson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 49 AND nome = 'Emile Smith Rowe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 49 AND nome = 'Emile Smith Rowe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 49 AND nome = 'Shea Charles';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 49 AND nome = 'Gonzalo García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 49 AND nome = 'Gonzalo García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 49 AND nome = 'Oscar Bobb';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 49 AND nome = 'Oscar Bobb';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 49 AND nome = 'Kevin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 49 AND nome = 'Kevin';

-- ---- Ipswich Town (Clube, Inglaterra) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(50, 'Ipswich Town', 'https://upload.wikimedia.org/wikipedia/en/4/43/Ipswich_Town.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0044A9' WHERE id_time_real = 50;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 50;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(50, 'Christian Walton', 'GOL', 74),
(50, 'Kjell Scherpen', 'GOL', 72),
(50, 'Abdoul Ouattara', 'LD', 72),
(50, 'Leif Davis', 'LE', 76),
(50, 'Dara O''Shea', 'ZAG', 76),
(50, 'Jacob Greaves', 'ZAG', 75),
(50, 'Issa Diop', 'ZAG', 75),
(50, 'Exequiel Palacios', 'MC', 79),
(50, 'Florentino', 'VOL', 77),
(50, 'Julio Enciso', 'MAT', 77),
(50, 'Azor Matusiwa', 'VOL', 75),
(50, 'Marcelino Núñez', 'MC', 75),
(50, 'Zian Flemming', 'ATA', 74),
(50, 'Abdul Fatawu', 'PD', 76),
(50, 'Jaden Philogene', 'PE', 75),
(50, 'Jack Clarke', 'PE', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 50 AND nome = 'Abdoul Ouattara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 50 AND nome = 'Abdoul Ouattara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 50 AND nome = 'Leif Davis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 50 AND nome = 'Dara O''Shea';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 50 AND nome = 'Jacob Greaves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 50 AND nome = 'Exequiel Palacios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 50 AND nome = 'Exequiel Palacios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 50 AND nome = 'Julio Enciso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 50 AND nome = 'Julio Enciso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 50 AND nome = 'Azor Matusiwa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 50 AND nome = 'Marcelino Núñez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 50 AND nome = 'Zian Flemming';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 50 AND nome = 'Abdul Fatawu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 50 AND nome = 'Jaden Philogene';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 50 AND nome = 'Jack Clarke';

-- ---- Coventry City (Clube, Inglaterra) ------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(51, 'Coventry City', 'https://upload.wikimedia.org/wikipedia/en/7/7b/Coventry_City_FC_crest.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#59CBE8' WHERE id_time_real = 51;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 51;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(51, 'Carl Rushworth', 'GOL', 73),
(51, 'Dan Bentley', 'GOL', 70),
(51, 'Milan van Ewijk', 'LD', 74),
(51, 'Jay Dasilva', 'LE', 72),
(51, 'Bobby Thomas', 'ZAG', 73),
(51, 'Aurèle Amenda', 'ZAG', 73),
(51, 'Ethan Pinnock', 'ZAG', 73),
(51, 'Gustavo Hamer', 'MC', 75),
(51, 'Jack Rudoni', 'MAT', 74),
(51, 'Victor Torp', 'MC', 73),
(51, 'Matt Grimes', 'VOL', 73),
(51, 'Caleb Yirenkyi', 'MC', 70),
(51, 'Haji Wright', 'ATA', 74),
(51, 'Taiwo Awoniyi', 'ATA', 73),
(51, 'Loum Tchaouna', 'PD', 74),
(51, 'Ephron Mason-Clark', 'PE', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 51 AND nome = 'Milan van Ewijk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 51 AND nome = 'Jay Dasilva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 51 AND nome = 'Gustavo Hamer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 51 AND nome = 'Jack Rudoni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 51 AND nome = 'Jack Rudoni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 51 AND nome = 'Victor Torp';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 51 AND nome = 'Victor Torp';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 51 AND nome = 'Matt Grimes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 51 AND nome = 'Caleb Yirenkyi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 51 AND nome = 'Haji Wright';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 51 AND nome = 'Loum Tchaouna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 51 AND nome = 'Ephron Mason-Clark';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 51 AND nome = 'Ephron Mason-Clark';

-- ---- Hull City (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(52, 'Hull City', 'https://upload.wikimedia.org/wikipedia/en/5/54/Hull_City_A.F.C._logo.svg', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F5A12D' WHERE id_time_real = 52;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Premier League') WHERE id_time_real = 52;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(52, 'Jack Butland', 'GOL', 74),
(52, 'Konstantinos Tzolakis', 'GOL', 73),
(52, 'Brooke Norton-Cuffy', 'LD', 73),
(52, 'Ryan Giles', 'LE', 73),
(52, 'John Egan', 'ZAG', 74),
(52, 'Nobel Mendy', 'ZAG', 72),
(52, 'Semi Ajayi', 'ZAG', 71),
(52, 'Hidemasa Morita', 'MC', 77),
(52, 'Regan Slater', 'VOL', 72),
(52, 'Tim Iroegbunam', 'MC', 72),
(52, 'Lucas Gourna-Douath', 'VOL', 72),
(52, 'Christos Mouzakitis', 'MC', 71),
(52, 'Oli McBurnie', 'ATA', 72),
(52, 'Mohamed Belloumi', 'PD', 73),
(52, 'Mohamed-Ali Cho', 'PD', 73),
(52, 'Sorba Thomas', 'PE', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 52 AND nome = 'Brooke Norton-Cuffy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 52 AND nome = 'Ryan Giles';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 52 AND nome = 'Nobel Mendy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 52 AND nome = 'Semi Ajayi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 52 AND nome = 'Hidemasa Morita';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 52 AND nome = 'Regan Slater';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 52 AND nome = 'Tim Iroegbunam';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 52 AND nome = 'Lucas Gourna-Douath';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 52 AND nome = 'Christos Mouzakitis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 52 AND nome = 'Christos Mouzakitis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 52 AND nome = 'Mohamed Belloumi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 52 AND nome = 'Mohamed-Ali Cho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 52 AND nome = 'Mohamed-Ali Cho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 52 AND nome = 'Sorba Thomas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 52 AND nome = 'Sorba Thomas';

-- ---- Atlético de Madrid (Clube, Espanha) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(53, 'Atlético de Madrid', 'https://upload.wikimedia.org/wikipedia/en/f/f9/Atletico_Madrid_Logo_2024.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#CB3524' WHERE id_time_real = 53;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 53;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(53, 'Jan Oblak', 'GOL', 86),
(53, 'Juan Musso', 'GOL', 77),
(53, 'Marcos Llorente', 'LD', 82),
(53, 'Alejandro Grimaldo', 'LE', 83),
(53, 'Cristian Romero', 'ZAG', 85),
(53, 'Dávid Hancko', 'ZAG', 82),
(53, 'Robin Le Normand', 'ZAG', 81),
(53, 'Morten Hjulmand', 'VOL', 83),
(53, 'Pablo Barrios', 'MC', 82),
(53, 'Koke', 'MC', 80),
(53, 'Johnny Cardoso', 'MC', 79),
(53, 'Kang-in Lee', 'MAT', 80),
(53, 'Julián Alvarez', 'ATA', 87),
(53, 'Ademola Lookman', 'PE', 84),
(53, 'Álex Baena', 'PE', 83),
(53, 'Giuliano Simeone', 'PD', 80);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 53 AND nome = 'Marcos Llorente';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 53 AND nome = 'Dávid Hancko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 53 AND nome = 'Morten Hjulmand';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 53 AND nome = 'Pablo Barrios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 53 AND nome = 'Pablo Barrios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 53 AND nome = 'Koke';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 53 AND nome = 'Johnny Cardoso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 53 AND nome = 'Kang-in Lee';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 53 AND nome = 'Kang-in Lee';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 53 AND nome = 'Julián Alvarez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 53 AND nome = 'Julián Alvarez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 53 AND nome = 'Ademola Lookman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 53 AND nome = 'Ademola Lookman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 53 AND nome = 'Álex Baena';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 53 AND nome = 'Álex Baena';

-- ---- Villarreal (Clube, Espanha) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(54, 'Villarreal', 'https://upload.wikimedia.org/wikipedia/en/b/b9/Villarreal_CF_logo-en.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFE667' WHERE id_time_real = 54;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 54;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(54, 'Luiz Júnior', 'GOL', 79),
(54, 'Péter Gulácsi', 'GOL', 76),
(54, 'Santiago Mouriño', 'LD', 78),
(54, 'Carlos Romero', 'LE', 77),
(54, 'Renato Veiga', 'ZAG', 80),
(54, 'Juan Foyth', 'ZAG', 79),
(54, 'Logan Costa', 'ZAG', 78),
(54, 'Pape Gueye', 'MC', 81),
(54, 'Santi Comesaña', 'MC', 78),
(54, 'Nathan Saliba', 'MC', 75),
(54, 'Carlos Macià', 'MC', 71),
(54, 'Georges Mikautadze', 'ATA', 80),
(54, 'Alberto Moleiro', 'PE', 81),
(54, 'Nicolas Pépé', 'PD', 79),
(54, 'Gerard Moreno', 'ATA', 79),
(54, 'Tajon Buchanan', 'PD', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 54 AND nome = 'Santiago Mouriño';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 54 AND nome = 'Carlos Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 54 AND nome = 'Renato Veiga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 54 AND nome = 'Renato Veiga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 54 AND nome = 'Juan Foyth';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 54 AND nome = 'Santi Comesaña';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 54 AND nome = 'Santi Comesaña';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 54 AND nome = 'Georges Mikautadze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 54 AND nome = 'Alberto Moleiro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 54 AND nome = 'Alberto Moleiro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 54 AND nome = 'Nicolas Pépé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 54 AND nome = 'Gerard Moreno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 54 AND nome = 'Tajon Buchanan';

-- ---- Real Sociedad (Clube, Espanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(55, 'Real Sociedad', 'https://upload.wikimedia.org/wikipedia/en/f/f1/Real_Sociedad_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0067B1' WHERE id_time_real = 55;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 55;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(55, 'Álex Remiro', 'GOL', 82),
(55, 'Unai Marrero', 'GOL', 70),
(55, 'Jon Aramburu', 'LD', 77),
(55, 'Sergio Gómez', 'LE', 78),
(55, 'Igor Zubeldia', 'ZAG', 79),
(55, 'Jon Pacheco', 'ZAG', 77),
(55, 'Jon Martín', 'ZAG', 75),
(55, 'Luka Sucic', 'MC', 78),
(55, 'Carlos Soler', 'MC', 79),
(55, 'Yangel Herrera', 'MC', 78),
(55, 'Beñat Turrientes', 'MC', 77),
(55, 'Jon Gorrotxategi', 'VOL', 77),
(55, 'Mikel Oyarzabal', 'ATA', 83),
(55, 'Takefusa Kubo', 'PD', 82),
(55, 'Ander Barrenetxea', 'PE', 78),
(55, 'Orri Óskarsson', 'ATA', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 55 AND nome = 'Sergio Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 55 AND nome = 'Igor Zubeldia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 55 AND nome = 'Luka Sucic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 55 AND nome = 'Carlos Soler';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 55 AND nome = 'Yangel Herrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 55 AND nome = 'Beñat Turrientes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 55 AND nome = 'Jon Gorrotxategi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 55 AND nome = 'Jon Gorrotxategi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 55 AND nome = 'Mikel Oyarzabal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 55 AND nome = 'Mikel Oyarzabal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 55 AND nome = 'Takefusa Kubo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 55 AND nome = 'Takefusa Kubo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 55 AND nome = 'Ander Barrenetxea';

-- ---- Real Betis (Clube, Espanha) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(56, 'Real Betis', 'https://upload.wikimedia.org/wikipedia/en/2/2f/Real_Betis_2022_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#00954C' WHERE id_time_real = 56;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 56;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(56, 'Álvaro Valles', 'GOL', 78),
(56, 'Diego Conde', 'GOL', 74),
(56, 'Héctor Bellerín', 'LD', 77),
(56, 'Junior Firpo', 'LE', 76),
(56, 'Natan', 'ZAG', 79),
(56, 'Diego Llorente', 'ZAG', 77),
(56, 'Valentín Gómez', 'ZAG', 76),
(56, 'Isco', 'MAT', 82),
(56, 'Giovani Lo Celso', 'MAT', 80),
(56, 'Pablo Fornals', 'MC', 79),
(56, 'Dani Ceballos', 'MC', 79),
(56, 'Marc Roca', 'VOL', 78),
(56, 'Antony', 'PD', 81),
(56, 'Abde Ezzalzouli', 'PE', 81),
(56, 'Cucho Hernández', 'ATA', 79),
(56, 'Troy Parrott', 'ATA', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 56 AND nome = 'Junior Firpo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 56 AND nome = 'Diego Llorente';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 56 AND nome = 'Valentín Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 56 AND nome = 'Isco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 56 AND nome = 'Isco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 56 AND nome = 'Giovani Lo Celso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 56 AND nome = 'Pablo Fornals';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 56 AND nome = 'Dani Ceballos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 56 AND nome = 'Marc Roca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 56 AND nome = 'Antony';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 56 AND nome = 'Abde Ezzalzouli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 56 AND nome = 'Troy Parrott';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 56 AND nome = 'Troy Parrott';

-- ---- Athletic Bilbao (Clube, Espanha) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(57, 'Athletic Bilbao', 'https://upload.wikimedia.org/wikipedia/en/9/98/Club_Athletic_Bilbao_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#EE2523' WHERE id_time_real = 57;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 57;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(57, 'Unai Simón', 'GOL', 85),
(57, 'Álex Padilla', 'GOL', 72),
(57, 'Jesús Areso', 'LD', 77),
(57, 'Yuri Berchiche', 'LE', 75),
(57, 'Dani Vivian', 'ZAG', 81),
(57, 'Aymeric Laporte', 'ZAG', 81),
(57, 'Aitor Paredes', 'ZAG', 78),
(57, 'Oihan Sancet', 'MAT', 82),
(57, 'Mikel Jauregizar', 'MC', 79),
(57, 'Iñigo Ruiz de Galarreta', 'MC', 78),
(57, 'Beñat Prados', 'MC', 77),
(57, 'Peio Canales', 'MAT', 74),
(57, 'Nico Williams', 'PE', 85),
(57, 'Iñaki Williams', 'ATA', 80),
(57, 'Gorka Guruzeta', 'ATA', 77),
(57, 'Álex Berenguer', 'PE', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 57 AND nome = 'Aitor Paredes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 57 AND nome = 'Oihan Sancet';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 57 AND nome = 'Mikel Jauregizar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 57 AND nome = 'Iñigo Ruiz de Galarreta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 57 AND nome = 'Iñigo Ruiz de Galarreta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 57 AND nome = 'Peio Canales';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 57 AND nome = 'Nico Williams';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 57 AND nome = 'Iñaki Williams';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 57 AND nome = 'Álex Berenguer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 57 AND nome = 'Álex Berenguer';

-- ---- Celta de Vigo (Clube, Espanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(58, 'Celta de Vigo', 'https://upload.wikimedia.org/wikipedia/en/1/12/RC_Celta_de_Vigo_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#8AC3EE' WHERE id_time_real = 58;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 58;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(58, 'Ionuț Radu', 'GOL', 77),
(58, 'Altay Bayındır', 'GOL', 74),
(58, 'Sergio Carreira', 'LD', 76),
(58, 'Javi Galán', 'LE', 75),
(58, 'Javi Rodríguez', 'ZAG', 76),
(58, 'Carl Starfelt', 'ZAG', 76),
(58, 'Marcos Alonso', 'ZAG', 76),
(58, 'Ilaix Moriba', 'MC', 77),
(58, 'Miguel Román', 'MC', 76),
(58, 'Aleix Febas', 'MC', 76),
(58, 'Iago Aspas', 'ATA', 78),
(58, 'Borja Iglesias', 'ATA', 77),
(58, 'Williot Swedberg', 'PE', 77),
(58, 'Ferran Jutglà', 'PD', 76),
(58, 'Hugo Álvarez', 'PE', 75),
(58, 'Couhaib Driouech', 'PE', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 58 AND nome = 'Sergio Carreira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 58 AND nome = 'Sergio Carreira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 58 AND nome = 'Javi Galán';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 58 AND nome = 'Javi Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 58 AND nome = 'Marcos Alonso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 58 AND nome = 'Ilaix Moriba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 58 AND nome = 'Ilaix Moriba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 58 AND nome = 'Aleix Febas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 58 AND nome = 'Iago Aspas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 58 AND nome = 'Williot Swedberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 58 AND nome = 'Williot Swedberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 58 AND nome = 'Ferran Jutglà';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 58 AND nome = 'Ferran Jutglà';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 58 AND nome = 'Hugo Álvarez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 58 AND nome = 'Couhaib Driouech';

-- ---- Sevilla (Clube, Espanha) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(59, 'Sevilla', 'https://upload.wikimedia.org/wikipedia/en/3/3b/Sevilla_FC_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 59;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 59;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(59, 'Odysseas Vlachodimos', 'GOL', 77),
(59, 'Fran González', 'GOL', 70),
(59, 'José Ángel Carmona', 'LD', 77),
(59, 'Gabriel Suazo', 'LE', 77),
(59, 'Kike Salas', 'ZAG', 77),
(59, 'Marcão', 'ZAG', 77),
(59, 'Andrés Castrín', 'ZAG', 75),
(59, 'Youssouf Fofana', 'MC', 80),
(59, 'Lucien Agoumé', 'VOL', 78),
(59, 'Giorgi Kochorashvili', 'MC', 75),
(59, 'Jon Guridi', 'MC', 74),
(59, 'Rubén Vargas', 'PE', 79),
(59, 'Chidera Ejuke', 'PE', 77),
(59, 'Lucas Stassin', 'ATA', 76),
(59, 'Isaac Romero', 'ATA', 76),
(59, 'Félix Correia', 'PE', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 59 AND nome = 'José Ángel Carmona';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 59 AND nome = 'Kike Salas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 59 AND nome = 'Marcão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 59 AND nome = 'Lucien Agoumé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 59 AND nome = 'Jon Guridi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 59 AND nome = 'Rubén Vargas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 59 AND nome = 'Rubén Vargas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 59 AND nome = 'Chidera Ejuke';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 59 AND nome = 'Chidera Ejuke';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 59 AND nome = 'Isaac Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 59 AND nome = 'Félix Correia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 59 AND nome = 'Félix Correia';

-- ---- Valencia (Clube, Espanha) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(60, 'Valencia', 'https://upload.wikimedia.org/wikipedia/en/c/ce/Valenciacf.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 60;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 60;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(60, 'Stole Dimitrievski', 'GOL', 76),
(60, 'Kayne van Oevelen', 'GOL', 71),
(60, 'Arnau Martínez', 'LD', 76),
(60, 'José Gayà', 'LE', 79),
(60, 'César Tárrega', 'ZAG', 76),
(60, 'Mouctar Diakhaby', 'ZAG', 76),
(60, 'Justin de Haas', 'ZAG', 75),
(60, 'Javi Guerra', 'MC', 79),
(60, 'Harvey Elliott', 'MAT', 79),
(60, 'Pepelu', 'VOL', 78),
(60, 'Guido Rodríguez', 'VOL', 78),
(60, 'Filip Ugrinic', 'MC', 76),
(60, 'Hugo Duro', 'ATA', 77),
(60, 'Diego López', 'PD', 77),
(60, 'Arnaut Danjuma', 'PE', 77),
(60, 'Luis Rioja', 'PD', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 60 AND nome = 'Arnau Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 60 AND nome = 'Arnau Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 60 AND nome = 'Mouctar Diakhaby';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 60 AND nome = 'Justin de Haas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 60 AND nome = 'Javi Guerra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 60 AND nome = 'Harvey Elliott';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 60 AND nome = 'Harvey Elliott';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 60 AND nome = 'Pepelu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 60 AND nome = 'Pepelu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 60 AND nome = 'Guido Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 60 AND nome = 'Filip Ugrinic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 60 AND nome = 'Hugo Duro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 60 AND nome = 'Hugo Duro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 60 AND nome = 'Diego López';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 60 AND nome = 'Diego López';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 60 AND nome = 'Arnaut Danjuma';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 60 AND nome = 'Arnaut Danjuma';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 60 AND nome = 'Luis Rioja';

-- ---- Espanyol (Clube, Espanha) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(61, 'Espanyol', 'https://upload.wikimedia.org/wikipedia/en/9/92/RCD_Espanyol_crest.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#007FC8' WHERE id_time_real = 61;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 61;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(61, 'Marko Dmitrovic', 'GOL', 78),
(61, 'Ángel Fortuño', 'GOL', 66),
(61, 'Omar El Hilali', 'LD', 76),
(61, 'Quilindschy Hartman', 'LE', 76),
(61, 'Leandro Cabrera', 'ZAG', 76),
(61, 'Clemens Riedel', 'ZAG', 74),
(61, 'Vanja Drkusic', 'ZAG', 74),
(61, 'Edu Expósito', 'MC', 77),
(61, 'Urko González de Zárate', 'VOL', 76),
(61, 'Pol Lozano', 'MC', 76),
(61, 'Gabriel Moscardo', 'VOL', 72),
(61, 'Roberto Fernández', 'ATA', 77),
(61, 'Javi Puado', 'PE', 77),
(61, 'Bryan Zaragoza', 'PE', 76),
(61, 'Tyrhys Dolan', 'PD', 75),
(61, 'Kike García', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 61 AND nome = 'Omar El Hilali';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 61 AND nome = 'Omar El Hilali';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 61 AND nome = 'Clemens Riedel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 61 AND nome = 'Vanja Drkusic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 61 AND nome = 'Vanja Drkusic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 61 AND nome = 'Edu Expósito';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 61 AND nome = 'Edu Expósito';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 61 AND nome = 'Urko González de Zárate';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 61 AND nome = 'Urko González de Zárate';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 61 AND nome = 'Roberto Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 61 AND nome = 'Roberto Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 61 AND nome = 'Javi Puado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 61 AND nome = 'Javi Puado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 61 AND nome = 'Bryan Zaragoza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 61 AND nome = 'Bryan Zaragoza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 61 AND nome = 'Tyrhys Dolan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 61 AND nome = 'Tyrhys Dolan';

-- ---- Deportivo La Coruña (Clube, Espanha) ---------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(62, 'Deportivo La Coruña', 'https://upload.wikimedia.org/wikipedia/en/5/56/RC_Deportivo_A_Coru%C3%B1a_logo_2026.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#0060A9' WHERE id_time_real = 62;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 62;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(62, 'Leo Román', 'GOL', 75),
(62, 'Álvaro Ferllo', 'GOL', 70),
(62, 'Adrià Altimira', 'LD', 72),
(62, 'Angeliño', 'LE', 77),
(62, 'José María Giménez', 'ZAG', 81),
(62, 'Dani Barcia', 'ZAG', 70),
(62, 'Bright Ede', 'ZAG', 68),
(62, 'Marc Casadó', 'VOL', 78),
(62, 'Lorenzo Amatucci', 'VOL', 75),
(62, 'Mario Soriano', 'MAT', 74),
(62, 'Riki Rodríguez', 'MC', 72),
(62, 'Yeremay Hernández', 'PE', 78),
(62, 'Pierre-Emerick Aubameyang', 'ATA', 77),
(62, 'Adama Traoré', 'PD', 76),
(62, 'David Mella', 'PD', 73),
(62, 'Zakaria Eddahchouri', 'ATA', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 62 AND nome = 'Adrià Altimira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 62 AND nome = 'Marc Casadó';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 62 AND nome = 'Lorenzo Amatucci';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 62 AND nome = 'Mario Soriano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 62 AND nome = 'Mario Soriano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 62 AND nome = 'Riki Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 62 AND nome = 'Yeremay Hernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 62 AND nome = 'Yeremay Hernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 62 AND nome = 'Pierre-Emerick Aubameyang';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 62 AND nome = 'Pierre-Emerick Aubameyang';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 62 AND nome = 'Adama Traoré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 62 AND nome = 'Adama Traoré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 62 AND nome = 'David Mella';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 62 AND nome = 'Zakaria Eddahchouri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 62 AND nome = 'Zakaria Eddahchouri';

-- ---- Racing Santander (Clube, Espanha) ------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(63, 'Racing Santander', 'https://upload.wikimedia.org/wikipedia/en/f/f5/Racing_de_Santander_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 63;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 63;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(63, 'Julen Agirrezabala', 'GOL', 76),
(63, 'Simon Eriksson', 'GOL', 66),
(63, 'Álvaro Mantilla', 'LD', 70),
(63, 'Aarón Martín', 'LE', 75),
(63, 'Jeanuël Belocian', 'ZAG', 74),
(63, 'Facundo González', 'ZAG', 72),
(63, 'Manu Hernando', 'ZAG', 70),
(63, 'Sergio Canales', 'MAT', 78),
(63, 'André Almeida', 'MAT', 74),
(63, 'Matteo Prati', 'VOL', 74),
(63, 'Iván Martín', 'MC', 73),
(63, 'Andrés Martín', 'PD', 74),
(63, 'Iñigo Vicente', 'PE', 74),
(63, 'Yassir Zabiri', 'ATA', 72),
(63, 'Pablo García', 'PD', 70),
(63, 'Asier Villalibre', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 63 AND nome = 'Álvaro Mantilla';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 63 AND nome = 'Aarón Martín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 63 AND nome = 'Jeanuël Belocian';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 63 AND nome = 'Sergio Canales';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 63 AND nome = 'Sergio Canales';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 63 AND nome = 'André Almeida';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 63 AND nome = 'André Almeida';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 63 AND nome = 'Matteo Prati';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 63 AND nome = 'Iván Martín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 63 AND nome = 'Andrés Martín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 63 AND nome = 'Andrés Martín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 63 AND nome = 'Iñigo Vicente';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 63 AND nome = 'Iñigo Vicente';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 63 AND nome = 'Yassir Zabiri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 63 AND nome = 'Yassir Zabiri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 63 AND nome = 'Pablo García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 63 AND nome = 'Pablo García';

-- ---- Rayo Vallecano (Clube, Espanha) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(64, 'Rayo Vallecano', 'https://upload.wikimedia.org/wikipedia/en/d/d8/Rayo_Vallecano_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 64;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 64;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(64, 'Augusto Batalla', 'GOL', 77),
(64, 'Emil Audero', 'GOL', 74),
(64, 'Andrei Rațiu', 'LD', 79),
(64, 'Adrià Pedrosa', 'LE', 75),
(64, 'Florian Lejeune', 'ZAG', 77),
(64, 'Luiz Felipe', 'ZAG', 76),
(64, 'Marash Kumbulla', 'ZAG', 76),
(64, 'Isi Palazón', 'MAT', 78),
(64, 'Pedro Díaz', 'MC', 77),
(64, 'Unai López', 'MC', 77),
(64, 'Óscar Valentín', 'MC', 76),
(64, 'Jorge de Frutos', 'PD', 79),
(64, 'Sergio Camello', 'ATA', 76),
(64, 'Álvaro García', 'PE', 76),
(64, 'Alemão', 'ATA', 74),
(64, 'Fran Pérez', 'PD', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 64 AND nome = 'Andrei Rațiu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 64 AND nome = 'Adrià Pedrosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 64 AND nome = 'Isi Palazón';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 64 AND nome = 'Isi Palazón';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 64 AND nome = 'Unai López';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 64 AND nome = 'Óscar Valentín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 64 AND nome = 'Jorge de Frutos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 64 AND nome = 'Jorge de Frutos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 64 AND nome = 'Álvaro García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 64 AND nome = 'Alemão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 64 AND nome = 'Fran Pérez';

-- ---- Levante (Clube, Espanha) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(65, 'Levante', 'https://upload.wikimedia.org/wikipedia/en/7/7b/Levante_Uni%C3%B3n_Deportiva%2C_S.A.D._logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#003E8A' WHERE id_time_real = 65;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 65;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(65, 'Mathew Ryan', 'GOL', 75),
(65, 'Pablo Campos', 'GOL', 68),
(65, 'Jeremy Toljan', 'LD', 72),
(65, 'Manu Sánchez', 'LE', 75),
(65, 'Aïssa Mandi', 'ZAG', 76),
(65, 'Adrián Dela', 'ZAG', 75),
(65, 'Axel Tape', 'ZAG', 70),
(65, 'Enzo Bardeli', 'MC', 74),
(65, 'Jon Ander Olasagasti', 'MC', 73),
(65, 'Oriol Rey', 'VOL', 73),
(65, 'Hugo Sotelo', 'MC', 72),
(65, 'Iván Romero', 'ATA', 75),
(65, 'Karl Etta Eyong', 'ATA', 74),
(65, 'Petar Ratkov', 'ATA', 73),
(65, 'Roger Brugué', 'PE', 73),
(65, 'Thiago Fernández', 'PE', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 65 AND nome = 'Jeremy Toljan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Jeremy Toljan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 65 AND nome = 'Manu Sánchez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Aïssa Mandi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Adrián Dela';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Axel Tape';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 65 AND nome = 'Enzo Bardeli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 65 AND nome = 'Enzo Bardeli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 65 AND nome = 'Jon Ander Olasagasti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 65 AND nome = 'Oriol Rey';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 65 AND nome = 'Oriol Rey';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Iván Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 65 AND nome = 'Iván Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 65 AND nome = 'Petar Ratkov';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Roger Brugué';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 65 AND nome = 'Roger Brugué';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 65 AND nome = 'Thiago Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 65 AND nome = 'Thiago Fernández';

-- ---- Getafe (Clube, Espanha) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(66, 'Getafe', 'https://upload.wikimedia.org/wikipedia/en/4/46/Getafe_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#005999' WHERE id_time_real = 66;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 66;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(66, 'David Soria', 'GOL', 77),
(66, 'Jiri Letacek', 'GOL', 70),
(66, 'Daniel Carvajal', 'LD', 79),
(66, 'Johan Mojica', 'LE', 74),
(66, 'Dakonam Djené', 'ZAG', 77),
(66, 'Abdel Abqar', 'ZAG', 75),
(66, 'Zaid Romero', 'ZAG', 74),
(66, 'Orel Mangala', 'VOL', 77),
(66, 'Mario Martín', 'VOL', 75),
(66, 'Nemanja Gudelj', 'VOL', 75),
(66, 'Ramón Terrats', 'MC', 73),
(66, 'Enes Ünal', 'ATA', 75),
(66, 'Borja Mayoral', 'ATA', 75),
(66, 'Martín Satriano', 'ATA', 74),
(66, 'Christantus Uche', 'ATA', 74),
(66, 'Juanmi', 'PE', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 66 AND nome = 'Dakonam Djené';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 66 AND nome = 'Dakonam Djené';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 66 AND nome = 'Zaid Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 66 AND nome = 'Orel Mangala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 66 AND nome = 'Mario Martín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 66 AND nome = 'Nemanja Gudelj';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 66 AND nome = 'Nemanja Gudelj';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 66 AND nome = 'Ramón Terrats';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 66 AND nome = 'Christantus Uche';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 66 AND nome = 'Christantus Uche';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 66 AND nome = 'Juanmi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 66 AND nome = 'Juanmi';

-- ---- Osasuna (Clube, Espanha) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(67, 'Osasuna', 'https://upload.wikimedia.org/wikipedia/en/3/38/CA_Osasuna_2024_crest.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#D91A21' WHERE id_time_real = 67;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 67;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(67, 'Sergio Herrera', 'GOL', 77),
(67, 'Aitor Fernández', 'GOL', 73),
(67, 'Valentin Rosier', 'LD', 75),
(67, 'Abel Bretones', 'LE', 75),
(67, 'Enzo Boyomo', 'ZAG', 79),
(67, 'Alejandro Catena', 'ZAG', 78),
(67, 'Jorge Herrando', 'ZAG', 74),
(67, 'Jon Moncayola', 'MC', 77),
(67, 'Aimar Oroz', 'MAT', 77),
(67, 'Lucas Torró', 'VOL', 76),
(67, 'Moi Gómez', 'MAT', 75),
(67, 'Ante Budimir', 'ATA', 79),
(67, 'Romain Del Castillo', 'PD', 77),
(67, 'Rubén García', 'PD', 76),
(67, 'Raúl Moro', 'PE', 73),
(67, 'Raúl García', 'ATA', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 67 AND nome = 'Abel Bretones';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 67 AND nome = 'Enzo Boyomo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 67 AND nome = 'Aimar Oroz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 67 AND nome = 'Aimar Oroz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 67 AND nome = 'Lucas Torró';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 67 AND nome = 'Moi Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 67 AND nome = 'Moi Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 67 AND nome = 'Romain Del Castillo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 67 AND nome = 'Rubén García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 67 AND nome = 'Rubén García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 67 AND nome = 'Raúl Moro';

-- ---- Alavés (Clube, Espanha) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(68, 'Alavés', 'https://upload.wikimedia.org/wikipedia/en/f/f8/Deportivo_Alaves_logo_%282020%29.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#0761AF' WHERE id_time_real = 68;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 68;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(68, 'Antonio Sivera', 'GOL', 77),
(68, 'Adrián Rodríguez', 'GOL', 64),
(68, 'Nahuel Tenaglia', 'LD', 76),
(68, 'Youssef Enríquez', 'LE', 71),
(68, 'Facundo Garcés', 'ZAG', 74),
(68, 'Ville Koski', 'ZAG', 72),
(68, 'Nicolás Valentini', 'ZAG', 72),
(68, 'Antonio Blanco', 'VOL', 77),
(68, 'Ander Guevara', 'MC', 76),
(68, 'Carles Aleñá', 'MC', 75),
(68, 'Pablo Ibáñez', 'MC', 75),
(68, 'Denis Suárez', 'MAT', 74),
(68, 'Toni Martínez', 'ATA', 76),
(68, 'Lucas Boyé', 'ATA', 76),
(68, 'Abde Rebbach', 'PE', 74),
(68, 'Ángel Pérez', 'PD', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 68 AND nome = 'Nahuel Tenaglia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 68 AND nome = 'Antonio Blanco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 68 AND nome = 'Ander Guevara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 68 AND nome = 'Carles Aleñá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 68 AND nome = 'Denis Suárez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 68 AND nome = 'Denis Suárez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 68 AND nome = 'Lucas Boyé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 68 AND nome = 'Abde Rebbach';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 68 AND nome = 'Abde Rebbach';

-- ---- Elche (Clube, Espanha) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(69, 'Elche', 'https://upload.wikimedia.org/wikipedia/en/a/a7/Elche_CF_logo.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 69;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 69;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(69, 'Alejandro Iturbe', 'GOL', 72),
(69, 'Matías Dituro', 'GOL', 70),
(69, 'Rubén Sánchez', 'LD', 70),
(69, 'Roy Revivo', 'LE', 70),
(69, 'Víctor Chust', 'ZAG', 73),
(69, 'Kevin Lomónaco', 'ZAG', 72),
(69, 'Bambo Diaby', 'ZAG', 70),
(69, 'Thomas Lemar', 'MAT', 75),
(69, 'Facundo Buonanotte', 'MAT', 75),
(69, 'Marc Aguado', 'VOL', 74),
(69, 'Gonzalo Villar', 'MC', 73),
(69, 'Martim Neto', 'MC', 72),
(69, 'Germán Valera', 'PE', 73),
(69, 'Ezequiel Ponce', 'ATA', 73),
(69, 'Fer Niño', 'ATA', 72),
(69, 'Grady Diangana', 'PD', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 69 AND nome = 'Rubén Sánchez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 69 AND nome = 'Bambo Diaby';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 69 AND nome = 'Bambo Diaby';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 69 AND nome = 'Thomas Lemar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 69 AND nome = 'Thomas Lemar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 69 AND nome = 'Facundo Buonanotte';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 69 AND nome = 'Marc Aguado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 69 AND nome = 'Martim Neto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 69 AND nome = 'Ezequiel Ponce';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 69 AND nome = 'Ezequiel Ponce';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 69 AND nome = 'Grady Diangana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 69 AND nome = 'Grady Diangana';

-- ---- Málaga (Clube, Espanha) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(70, 'Málaga', 'https://upload.wikimedia.org/wikipedia/en/6/6d/M%C3%A1laga_CF.svg', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-4-3', cor_principal = '#5AB4E5' WHERE id_time_real = 70;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'LaLiga') WHERE id_time_real = 70;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(70, 'Alfonso Herrero', 'GOL', 70),
(70, 'Carlos López', 'GOL', 62),
(70, 'Carlos Puga', 'LD', 68),
(70, 'Adam Aznou', 'LE', 68),
(70, 'Fernando Calero', 'ZAG', 72),
(70, 'Einar Galilea', 'ZAG', 70),
(70, 'Juan Berrocal', 'ZAG', 70),
(70, 'Jens Cajuste', 'VOL', 74),
(70, 'Pablo Martínez', 'MC', 70),
(70, 'Dani Lorenzo', 'MAT', 70),
(70, 'Izan Merino', 'MC', 68),
(70, 'David Larrubia', 'PD', 72),
(70, 'Chupe', 'ATA', 71),
(70, 'Joaquín Muñoz', 'PE', 70),
(70, 'Julen Lobete', 'PE', 69),
(70, 'Juan Cruz', 'PE', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 70 AND nome = 'Carlos Puga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 70 AND nome = 'Adam Aznou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 70 AND nome = 'Adam Aznou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 70 AND nome = 'Einar Galilea';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 70 AND nome = 'Jens Cajuste';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 70 AND nome = 'Pablo Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 70 AND nome = 'Dani Lorenzo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 70 AND nome = 'Izan Merino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 70 AND nome = 'David Larrubia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 70 AND nome = 'David Larrubia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 70 AND nome = 'Joaquín Muñoz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 70 AND nome = 'Joaquín Muñoz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 70 AND nome = 'Julen Lobete';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 70 AND nome = 'Julen Lobete';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 70 AND nome = 'Juan Cruz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 70 AND nome = 'Juan Cruz';

-- ---- Juventus (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(71, 'Juventus', 'https://upload.wikimedia.org/wikipedia/commons/e/ed/Juventus_FC_-_logo_black_%28Italy%2C_2020%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 71;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 71;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(71, 'Guglielmo Vicario', 'GOL', 84),
(71, 'Kamil Grabara', 'GOL', 79),
(71, 'Zeki Çelik', 'LD', 77),
(71, 'Andrea Cambiaso', 'LE', 81),
(71, 'Bremer', 'ZAG', 84),
(71, 'Pierre Kalulu', 'ZAG', 81),
(71, 'Lloyd Kelly', 'ZAG', 79),
(71, 'Khéphren Thuram', 'MC', 82),
(71, 'Manuel Locatelli', 'VOL', 81),
(71, 'Teun Koopmeiners', 'VOL', 79),
(71, 'Weston McKennie', 'MC', 79),
(71, 'Pape Matar Sarr', 'MC', 79),
(71, 'Kenan Yıldız', 'PE', 85),
(71, 'Nick Woltemade', 'ATA', 82),
(71, 'Francisco Conceição', 'PD', 80),
(71, 'Randal Kolo Muani', 'ATA', 80);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 71 AND nome = 'Zeki Çelik';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 71 AND nome = 'Zeki Çelik';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 71 AND nome = 'Andrea Cambiaso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 71 AND nome = 'Andrea Cambiaso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 71 AND nome = 'Pierre Kalulu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 71 AND nome = 'Lloyd Kelly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 71 AND nome = 'Khéphren Thuram';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 71 AND nome = 'Manuel Locatelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 71 AND nome = 'Teun Koopmeiners';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 71 AND nome = 'Weston McKennie';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 71 AND nome = 'Pape Matar Sarr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 71 AND nome = 'Kenan Yıldız';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 71 AND nome = 'Kenan Yıldız';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 71 AND nome = 'Nick Woltemade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 71 AND nome = 'Francisco Conceição';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 71 AND nome = 'Francisco Conceição';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 71 AND nome = 'Randal Kolo Muani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 71 AND nome = 'Randal Kolo Muani';

-- ---- Como (Clube, Itália) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(72, 'Como', 'https://upload.wikimedia.org/wikipedia/commons/9/99/Calcio_Como_-_logo_%28Italy%2C_2019-%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#003DA5' WHERE id_time_real = 72;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 72;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(72, 'Robert Sánchez', 'GOL', 80),
(72, 'Jean Butez', 'GOL', 77),
(72, 'Yan Couto', 'LD', 78),
(72, 'Álex Valle', 'LE', 76),
(72, 'Trevoh Chalobah', 'ZAG', 80),
(72, 'Jacobo Ramón', 'ZAG', 78),
(72, 'Marc Oliver Kempf', 'ZAG', 76),
(72, 'Nico Paz', 'MAT', 84),
(72, 'Martin Baturina', 'MAT', 80),
(72, 'Máximo Perrone', 'VOL', 80),
(72, 'Lucas Da Cunha', 'MC', 79),
(72, 'Samuele Ricci', 'VOL', 79),
(72, 'Moise Kean', 'ATA', 81),
(72, 'Assane Diao', 'PE', 79),
(72, 'Jesús Rodríguez', 'PE', 78),
(72, 'Anastasios Douvikas', 'ATA', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 72 AND nome = 'Yan Couto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 72 AND nome = 'Trevoh Chalobah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 72 AND nome = 'Trevoh Chalobah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 72 AND nome = 'Marc Oliver Kempf';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 72 AND nome = 'Nico Paz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 72 AND nome = 'Nico Paz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 72 AND nome = 'Martin Baturina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 72 AND nome = 'Martin Baturina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 72 AND nome = 'Máximo Perrone';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 72 AND nome = 'Lucas Da Cunha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 72 AND nome = 'Lucas Da Cunha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 72 AND nome = 'Samuele Ricci';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 72 AND nome = 'Moise Kean';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 72 AND nome = 'Moise Kean';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 72 AND nome = 'Assane Diao';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 72 AND nome = 'Assane Diao';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 72 AND nome = 'Jesús Rodríguez';

-- ---- Napoli (Clube, Itália) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(73, 'Napoli', 'https://upload.wikimedia.org/wikipedia/commons/4/4d/SSC_Napoli_2025_%28white_and_azure%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#12A0D7' WHERE id_time_real = 73;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 73;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(73, 'Vanja Milinković-Savić', 'GOL', 82),
(73, 'Alex Meret', 'GOL', 80),
(73, 'Giovanni Di Lorenzo', 'LD', 82),
(73, 'Mathías Olivera', 'LE', 80),
(73, 'Alessandro Buongiorno', 'ZAG', 83),
(73, 'Amir Rrahmani', 'ZAG', 81),
(73, 'Sam Beukema', 'ZAG', 80),
(73, 'Scott McTominay', 'MC', 86),
(73, 'Kevin De Bruyne', 'MAT', 85),
(73, 'Stanislav Lobotka', 'VOL', 84),
(73, 'Frank Anguissa', 'MC', 82),
(73, 'Billy Gilmour', 'VOL', 80),
(73, 'Rasmus Højlund', 'ATA', 82),
(73, 'David Neres', 'PD', 81),
(73, 'Noa Lang', 'PE', 80),
(73, 'Matteo Politano', 'PD', 79);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 73 AND nome = 'Giovanni Di Lorenzo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 73 AND nome = 'Giovanni Di Lorenzo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 73 AND nome = 'Mathías Olivera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 73 AND nome = 'Mathías Olivera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 73 AND nome = 'Alessandro Buongiorno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 73 AND nome = 'Scott McTominay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 73 AND nome = 'Scott McTominay';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 73 AND nome = 'Kevin De Bruyne';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 73 AND nome = 'Stanislav Lobotka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 73 AND nome = 'Frank Anguissa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 73 AND nome = 'Billy Gilmour';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 73 AND nome = 'David Neres';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 73 AND nome = 'David Neres';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 73 AND nome = 'Noa Lang';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 73 AND nome = 'Noa Lang';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 73 AND nome = 'Matteo Politano';

-- ---- Atalanta (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(74, 'Atalanta', 'https://upload.wikimedia.org/wikipedia/commons/0/0c/Atalanta_BC.png', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#1E71B8' WHERE id_time_real = 74;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 74;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(74, 'Marco Carnesecchi', 'GOL', 83),
(74, 'Marco Sportiello', 'GOL', 74),
(74, 'Raoul Bellanova', 'LD', 79),
(74, 'Lorenzo Bernasconi', 'LE', 76),
(74, 'Giorgio Scalvini', 'ZAG', 81),
(74, 'Isak Hien', 'ZAG', 81),
(74, 'Odilon Kossounou', 'ZAG', 79),
(74, 'Charles De Ketelaere', 'MAT', 83),
(74, 'Éderson', 'MC', 82),
(74, 'Franck Kessié', 'MC', 79),
(74, 'Mario Pašalić', 'MC', 79),
(74, 'Lazar Samardžić', 'MAT', 79),
(74, 'Nikola Krstović', 'ATA', 80),
(74, 'Gianluca Scamacca', 'ATA', 80),
(74, 'Giacomo Raspadori', 'ATA', 80),
(74, 'Nicola Zalewski', 'PE', 78);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 74 AND nome = 'Raoul Bellanova';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 74 AND nome = 'Lorenzo Bernasconi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 74 AND nome = 'Lorenzo Bernasconi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 74 AND nome = 'Giorgio Scalvini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 74 AND nome = 'Odilon Kossounou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 74 AND nome = 'Charles De Ketelaere';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 74 AND nome = 'Charles De Ketelaere';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 74 AND nome = 'Éderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 74 AND nome = 'Éderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 74 AND nome = 'Franck Kessié';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 74 AND nome = 'Mario Pašalić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 74 AND nome = 'Mario Pašalić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 74 AND nome = 'Lazar Samardžić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 74 AND nome = 'Giacomo Raspadori';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 74 AND nome = 'Nicola Zalewski';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 74 AND nome = 'Nicola Zalewski';

-- ---- Roma (Clube, Itália) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(75, 'Roma', 'https://upload.wikimedia.org/wikipedia/en/f/f7/AS_Roma_logo_%282017%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#8E1F2F' WHERE id_time_real = 75;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 75;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(75, 'Mile Svilar', 'GOL', 86),
(75, 'Pierluigi Gollini', 'GOL', 74),
(75, 'Wesley', 'LD', 80),
(75, 'Nahuel Molina', 'LD', 79),
(75, 'Evan Ndicka', 'ZAG', 82),
(75, 'Gianluca Mancini', 'ZAG', 81),
(75, 'Mario Hermoso', 'ZAG', 79),
(75, 'Manu Koné', 'MC', 80),
(75, 'Bryan Cristante', 'VOL', 79),
(75, 'Lorenzo Pellegrini', 'MAT', 79),
(75, 'Niccolò Pisilli', 'MC', 77),
(75, 'Marten de Roon', 'VOL', 77),
(75, 'Paulo Dybala', 'ATA', 82),
(75, 'Donyell Malen', 'ATA', 82),
(75, 'Matías Soulé', 'PD', 81),
(75, 'Santiago Castro', 'ATA', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 75 AND nome = 'Wesley';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 75 AND nome = 'Nahuel Molina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 75 AND nome = 'Gianluca Mancini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 75 AND nome = 'Mario Hermoso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 75 AND nome = 'Manu Koné';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 75 AND nome = 'Manu Koné';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 75 AND nome = 'Bryan Cristante';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 75 AND nome = 'Bryan Cristante';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 75 AND nome = 'Lorenzo Pellegrini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 75 AND nome = 'Niccolò Pisilli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 75 AND nome = 'Niccolò Pisilli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 75 AND nome = 'Marten de Roon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 75 AND nome = 'Marten de Roon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 75 AND nome = 'Paulo Dybala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 75 AND nome = 'Donyell Malen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 75 AND nome = 'Donyell Malen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 75 AND nome = 'Matías Soulé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 75 AND nome = 'Matías Soulé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 75 AND nome = 'Santiago Castro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 75 AND nome = 'Santiago Castro';

-- ---- Fiorentina (Clube, Itália) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(76, 'Fiorentina', 'https://upload.wikimedia.org/wikipedia/commons/8/8c/ACF_Fiorentina_-_logo_%28Italy%2C_2022%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#482E92' WHERE id_time_real = 76;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 76;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(76, 'David de Gea', 'GOL', 84),
(76, 'Oliver Christensen', 'GOL', 74),
(76, 'Dodô', 'LD', 80),
(76, 'Fabiano Parisi', 'LE', 77),
(76, 'Radu Drăgușin', 'ZAG', 78),
(76, 'Marin Pongracic', 'ZAG', 77),
(76, 'Luca Ranieri', 'ZAG', 77),
(76, 'Nicolò Fagioli', 'MC', 79),
(76, 'Arthur Atta', 'MC', 77),
(76, 'Cher Ndour', 'MC', 76),
(76, 'Marco Brescianini', 'MC', 76),
(76, 'Pedro Gonçalves', 'PE', 81),
(76, 'Franco Mastantuono', 'PD', 79),
(76, 'Beto', 'ATA', 77),
(76, 'Wilfried Gnonto', 'PD', 76),
(76, 'Mateo Pellegrino', 'ATA', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 76 AND nome = 'Dodô';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 76 AND nome = 'Fabiano Parisi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 76 AND nome = 'Fabiano Parisi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 76 AND nome = 'Radu Drăgușin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 76 AND nome = 'Luca Ranieri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 76 AND nome = 'Nicolò Fagioli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 76 AND nome = 'Nicolò Fagioli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 76 AND nome = 'Arthur Atta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 76 AND nome = 'Cher Ndour';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 76 AND nome = 'Cher Ndour';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 76 AND nome = 'Marco Brescianini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 76 AND nome = 'Marco Brescianini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 76 AND nome = 'Pedro Gonçalves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 76 AND nome = 'Pedro Gonçalves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 76 AND nome = 'Franco Mastantuono';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 76 AND nome = 'Wilfried Gnonto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 76 AND nome = 'Wilfried Gnonto';

-- ---- Lazio (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(77, 'Lazio', 'https://upload.wikimedia.org/wikipedia/en/c/ce/S.S._Lazio_badge.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#87D8F7' WHERE id_time_real = 77;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 77;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(77, 'Christos Mandas', 'GOL', 78),
(77, 'Edoardo Motta', 'GOL', 75),
(77, 'Adam Marusic', 'LD', 76),
(77, 'Nuno Tavares', 'LE', 79),
(77, 'Danilho Doekhi', 'ZAG', 78),
(77, 'Oliver Provstgaard', 'ZAG', 77),
(77, 'Josip Sutalo', 'ZAG', 77),
(77, 'Nicolò Rovella', 'VOL', 81),
(77, 'Davide Frattesi', 'MC', 80),
(77, 'Kenneth Taylor', 'MC', 78),
(77, 'Danilo Cataldi', 'VOL', 75),
(77, 'Fisayo Dele-Bashiru', 'MC', 74),
(77, 'Mattia Zaccagni', 'PE', 81),
(77, 'Gustav Isaksen', 'PD', 79),
(77, 'Albert Gudmundsson', 'ATA', 79),
(77, 'Andrea Pinamonti', 'ATA', 77);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 77 AND nome = 'Adam Marusic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 77 AND nome = 'Adam Marusic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 77 AND nome = 'Nuno Tavares';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 77 AND nome = 'Nuno Tavares';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 77 AND nome = 'Nicolò Rovella';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 77 AND nome = 'Davide Frattesi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 77 AND nome = 'Kenneth Taylor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 77 AND nome = 'Kenneth Taylor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 77 AND nome = 'Danilo Cataldi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 77 AND nome = 'Fisayo Dele-Bashiru';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 77 AND nome = 'Mattia Zaccagni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 77 AND nome = 'Mattia Zaccagni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 77 AND nome = 'Gustav Isaksen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 77 AND nome = 'Gustav Isaksen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 77 AND nome = 'Albert Gudmundsson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 77 AND nome = 'Albert Gudmundsson';

-- ---- Bologna (Clube, Itália) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(78, 'Bologna', 'https://upload.wikimedia.org/wikipedia/commons/5/5b/Bologna_F.C._1909_logo.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1A2F48' WHERE id_time_real = 78;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 78;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(78, 'Lukasz Skorupski', 'GOL', 78),
(78, 'Massimo Pessina', 'GOL', 66),
(78, 'Emil Holm', 'LD', 77),
(78, 'Juan Miranda', 'LE', 78),
(78, 'Arthur Theate', 'ZAG', 79),
(78, 'Torbjørn Heggem', 'ZAG', 77),
(78, 'Martin Vitík', 'ZAG', 76),
(78, 'Lewis Ferguson', 'MC', 80),
(78, 'Jens Odgaard', 'MAT', 77),
(78, 'Tommaso Pobega', 'MC', 76),
(78, 'Nikola Moro', 'VOL', 76),
(78, 'Riccardo Orsolini', 'PD', 81),
(78, 'Artem Dovbyk', 'ATA', 80),
(78, 'Roberto Piccoli', 'ATA', 77),
(78, 'Nicolò Cambiaghi', 'PE', 77),
(78, 'Federico Bernardeschi', 'PD', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 78 AND nome = 'Emil Holm';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 78 AND nome = 'Emil Holm';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 78 AND nome = 'Juan Miranda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 78 AND nome = 'Arthur Theate';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 78 AND nome = 'Torbjørn Heggem';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 78 AND nome = 'Torbjørn Heggem';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 78 AND nome = 'Lewis Ferguson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 78 AND nome = 'Lewis Ferguson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 78 AND nome = 'Jens Odgaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 78 AND nome = 'Tommaso Pobega';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 78 AND nome = 'Tommaso Pobega';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 78 AND nome = 'Nikola Moro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 78 AND nome = 'Riccardo Orsolini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 78 AND nome = 'Nicolò Cambiaghi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 78 AND nome = 'Nicolò Cambiaghi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 78 AND nome = 'Federico Bernardeschi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 78 AND nome = 'Federico Bernardeschi';

-- ---- Sassuolo (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(79, 'Sassuolo', 'https://upload.wikimedia.org/wikipedia/en/1/1c/US_Sassuolo_Calcio_logo.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#00A752' WHERE id_time_real = 79;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 79;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(79, 'Arijanet Murić', 'GOL', 77),
(79, 'Stefano Turati', 'GOL', 72),
(79, 'Sebastian Walukiewicz', 'LD', 74),
(79, 'Josh Doig', 'LE', 74),
(79, 'Jay Idzes', 'ZAG', 77),
(79, 'Duje Caleta-Car', 'ZAG', 75),
(79, 'Fali Candé', 'ZAG', 72),
(79, 'Ismaël Koné', 'MC', 78),
(79, 'Kristian Thorstvedt', 'MC', 76),
(79, 'Daniel Boloca', 'VOL', 73),
(79, 'Luca Lipani', 'VOL', 72),
(79, 'Domenico Berardi', 'PD', 79),
(79, 'Armand Laurienté', 'PE', 79),
(79, 'Sebastiano Esposito', 'ATA', 75),
(79, 'Cristian Volpato', 'PD', 73),
(79, 'Kieron Bowie', 'ATA', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 79 AND nome = 'Sebastian Walukiewicz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 79 AND nome = 'Josh Doig';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 79 AND nome = 'Jay Idzes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 79 AND nome = 'Fali Candé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 79 AND nome = 'Ismaël Koné';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 79 AND nome = 'Ismaël Koné';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 79 AND nome = 'Kristian Thorstvedt';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 79 AND nome = 'Daniel Boloca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 79 AND nome = 'Luca Lipani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 79 AND nome = 'Domenico Berardi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 79 AND nome = 'Armand Laurienté';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 79 AND nome = 'Armand Laurienté';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 79 AND nome = 'Sebastiano Esposito';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 79 AND nome = 'Cristian Volpato';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 79 AND nome = 'Kieron Bowie';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 79 AND nome = 'Kieron Bowie';

-- ---- Torino (Clube, Itália) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(80, 'Torino', 'https://upload.wikimedia.org/wikipedia/en/2/2e/Torino_FC_Logo.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#881F19' WHERE id_time_real = 80;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 80;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(80, 'Lucas Perri', 'GOL', 77),
(80, 'Franco Israel', 'GOL', 72),
(80, 'Rafik Belghali', 'LD', 74),
(80, 'Ricardo Rodríguez', 'LE', 76),
(80, 'Saúl Coco', 'ZAG', 76),
(80, 'Ardian Ismajli', 'ZAG', 75),
(80, 'Pietro Comuzzo', 'ZAG', 75),
(80, 'Nikola Vlašić', 'MAT', 78),
(80, 'Rolando Mandragora', 'VOL', 77),
(80, 'Cesare Casadei', 'MC', 76),
(80, 'Gvidas Gineitis', 'MC', 74),
(80, 'Emirhan İlkhan', 'VOL', 73),
(80, 'Giovanni Simeone', 'ATA', 76),
(80, 'Ché Adams', 'ATA', 76),
(80, 'Duván Zapata', 'ATA', 76),
(80, 'Zakaria Aboukhlal', 'PD', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 80 AND nome = 'Rafik Belghali';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 80 AND nome = 'Ricardo Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 80 AND nome = 'Ricardo Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 80 AND nome = 'Saúl Coco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 80 AND nome = 'Ardian Ismajli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 80 AND nome = 'Nikola Vlašić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 80 AND nome = 'Nikola Vlašić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 80 AND nome = 'Rolando Mandragora';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 80 AND nome = 'Cesare Casadei';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 80 AND nome = 'Cesare Casadei';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 80 AND nome = 'Gvidas Gineitis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 80 AND nome = 'Emirhan İlkhan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 80 AND nome = 'Ché Adams';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 80 AND nome = 'Ché Adams';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 80 AND nome = 'Zakaria Aboukhlal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 80 AND nome = 'Zakaria Aboukhlal';

-- ---- Genoa (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(81, 'Genoa', 'https://upload.wikimedia.org/wikipedia/en/2/2c/Genoa_CFC_crest.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#A51D2D' WHERE id_time_real = 81;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 81;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(81, 'Justin Bijlow', 'GOL', 76),
(81, 'Franz Stolz', 'GOL', 68),
(81, 'Cody Drameh', 'LD', 72),
(81, 'Mario Mitaj', 'LE', 72),
(81, 'Johan Vásquez', 'ZAG', 78),
(81, 'Leo Østigård', 'ZAG', 77),
(81, 'Alessandro Marcandalli', 'ZAG', 74),
(81, 'Morten Frendrup', 'VOL', 78),
(81, 'Djibril Sow', 'MC', 76),
(81, 'Tommaso Baldanzi', 'MAT', 76),
(81, 'Hamed Traoré', 'MC', 75),
(81, 'Mikael Egill Ellertsson', 'MC', 74),
(81, 'Lorenzo Colombo', 'ATA', 76),
(81, 'Vitinha', 'ATA', 75),
(81, 'Stephan El Shaarawy', 'PE', 75),
(81, 'Lorenzo Venturino', 'PD', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 81 AND nome = 'Cody Drameh';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 81 AND nome = 'Cody Drameh';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 81 AND nome = 'Mario Mitaj';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 81 AND nome = 'Johan Vásquez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 81 AND nome = 'Morten Frendrup';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 81 AND nome = 'Djibril Sow';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 81 AND nome = 'Tommaso Baldanzi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 81 AND nome = 'Tommaso Baldanzi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 81 AND nome = 'Hamed Traoré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 81 AND nome = 'Vitinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 81 AND nome = 'Stephan El Shaarawy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 81 AND nome = 'Lorenzo Venturino';

-- ---- Udinese (Clube, Itália) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(82, 'Udinese', 'https://upload.wikimedia.org/wikipedia/en/c/ce/Udinese_Calcio_logo.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#1C1C1C' WHERE id_time_real = 82;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 82;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(82, 'Maduka Okoye', 'GOL', 77),
(82, 'Bartosz Mrozek', 'GOL', 70),
(82, 'Alessandro Zanoli', 'LD', 73),
(82, 'Hassane Kamara', 'LE', 75),
(82, 'Oumar Solet', 'ZAG', 79),
(82, 'David Alaba', 'ZAG', 78),
(82, 'Nicolò Bertola', 'ZAG', 74),
(82, 'Jurgen Ekkelenkamp', 'MC', 76),
(82, 'Jesper Karlström', 'VOL', 76),
(82, 'Sandi Lovrić', 'MC', 75),
(82, 'Jakub Piotrowski', 'MC', 74),
(82, 'Lennon Miller', 'MC', 72),
(82, 'Nicolò Zaniolo', 'ATA', 77),
(82, 'Keinan Davis', 'ATA', 75),
(82, 'Vakoun Bayo', 'ATA', 73),
(82, 'Lazar Jovanovic', 'PD', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 82 AND nome = 'Alessandro Zanoli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 82 AND nome = 'Alessandro Zanoli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 82 AND nome = 'Hassane Kamara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 82 AND nome = 'Hassane Kamara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 82 AND nome = 'Oumar Solet';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 82 AND nome = 'David Alaba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 82 AND nome = 'Jurgen Ekkelenkamp';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 82 AND nome = 'Jesper Karlström';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 82 AND nome = 'Sandi Lovrić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 82 AND nome = 'Sandi Lovrić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 82 AND nome = 'Jakub Piotrowski';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 82 AND nome = 'Jakub Piotrowski';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 82 AND nome = 'Lennon Miller';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 82 AND nome = 'Lennon Miller';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 82 AND nome = 'Nicolò Zaniolo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 82 AND nome = 'Nicolò Zaniolo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 82 AND nome = 'Lazar Jovanovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 82 AND nome = 'Lazar Jovanovic';

-- ---- Parma (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(83, 'Parma', 'https://upload.wikimedia.org/wikipedia/commons/9/97/Logo_Parma_Calcio_1913_%28adozione_2016%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD200' WHERE id_time_real = 83;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 83;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(83, 'Edoardo Corvi', 'GOL', 72),
(83, 'Giovanni Daffara', 'GOL', 70),
(83, 'Enrico Delprato', 'LD', 74),
(83, 'Emanuele Valeri', 'LE', 73),
(83, 'Diego Carlos', 'ZAG', 76),
(83, 'Mariano Troilo', 'ZAG', 74),
(83, 'Abdoulaye Ndiaye', 'ZAG', 74),
(83, 'Mandela Keita', 'VOL', 77),
(83, 'Adrián Bernabé', 'MC', 77),
(83, 'Vincent Sierro', 'MC', 74),
(83, 'Hans Nicolussi Caviglia', 'VOL', 74),
(83, 'Christian Ordóñez', 'MC', 73),
(83, 'El Bilal Touré', 'PE', 75),
(83, 'Matija Frigan', 'ATA', 73),
(83, 'David Romero', 'ATA', 72),
(83, 'Pontus Almqvist', 'PD', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 83 AND nome = 'Enrico Delprato';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 83 AND nome = 'Enrico Delprato';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 83 AND nome = 'Emanuele Valeri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 83 AND nome = 'Mandela Keita';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 83 AND nome = 'Adrián Bernabé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 83 AND nome = 'Adrián Bernabé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 83 AND nome = 'Vincent Sierro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 83 AND nome = 'Vincent Sierro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 83 AND nome = 'Hans Nicolussi Caviglia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 83 AND nome = 'Christian Ordóñez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 83 AND nome = 'Christian Ordóñez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 83 AND nome = 'El Bilal Touré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 83 AND nome = 'El Bilal Touré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 83 AND nome = 'Matija Frigan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 83 AND nome = 'Pontus Almqvist';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 83 AND nome = 'Pontus Almqvist';

-- ---- Cagliari (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(84, 'Cagliari', 'https://upload.wikimedia.org/wikipedia/en/6/61/Cagliari_Calcio_1920.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#A6192E' WHERE id_time_real = 84;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 84;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(84, 'Elia Caprile', 'GOL', 77),
(84, 'Alen Sherri', 'GOL', 68),
(84, 'Yukinari Sugawara', 'LD', 73),
(84, 'Adam Obert', 'LE', 74),
(84, 'Yerry Mina', 'ZAG', 76),
(84, 'Zé Pedro', 'ZAG', 73),
(84, 'Juan Rodríguez', 'ZAG', 73),
(84, 'Michel Adopo', 'MC', 75),
(84, 'Harry Winks', 'VOL', 75),
(84, 'Jacopo Fazzini', 'MC', 74),
(84, 'Daniel Maldini', 'MAT', 74),
(84, 'Alessandro Deiola', 'MC', 73),
(84, 'M''Bala Nzola', 'ATA', 74),
(84, 'Mattia Felici', 'PE', 72),
(84, 'Kevin Carlos', 'ATA', 72),
(84, 'Paul Mendy', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 84 AND nome = 'Yukinari Sugawara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 84 AND nome = 'Yukinari Sugawara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 84 AND nome = 'Adam Obert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 84 AND nome = 'Adam Obert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 84 AND nome = 'Zé Pedro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 84 AND nome = 'Juan Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 84 AND nome = 'Michel Adopo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 84 AND nome = 'Michel Adopo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 84 AND nome = 'Harry Winks';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 84 AND nome = 'Jacopo Fazzini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 84 AND nome = 'Daniel Maldini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 84 AND nome = 'Daniel Maldini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 84 AND nome = 'Alessandro Deiola';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 84 AND nome = 'M''Bala Nzola';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 84 AND nome = 'Mattia Felici';

-- ---- Venezia (Clube, Itália) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(85, 'Venezia', 'https://upload.wikimedia.org/wikipedia/en/3/39/Venezia_FC_crest.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#1C1C1C' WHERE id_time_real = 85;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 85;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(85, 'Filip Stanković', 'GOL', 74),
(85, 'Lorenzo Montipò', 'GOL', 73),
(85, 'Thierry Correia', 'LD', 72),
(85, 'Armel Bella-Kotchap', 'ZAG', 75),
(85, 'Marin Šverko', 'ZAG', 72),
(85, 'Matías Moreno', 'ZAG', 72),
(85, 'Joël Schingtienne', 'ZAG', 72),
(85, 'Gianluca Busio', 'VOL', 75),
(85, 'Simon Sohm', 'MC', 75),
(85, 'Toma Bašić', 'MC', 73),
(85, 'Kike Pérez', 'MC', 72),
(85, 'Matteo Dagasso', 'MC', 70),
(85, 'Akor Adams', 'ATA', 75),
(85, 'Albion Rrahmani', 'ATA', 72),
(85, 'John Yeboah', 'ATA', 72),
(85, 'Andrea Adorante', 'ATA', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 85 AND nome = 'Thierry Correia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 85 AND nome = 'Marin Šverko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 85 AND nome = 'Joël Schingtienne';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 85 AND nome = 'Gianluca Busio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 85 AND nome = 'Simon Sohm';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 85 AND nome = 'Simon Sohm';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 85 AND nome = 'Toma Bašić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 85 AND nome = 'Kike Pérez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 85 AND nome = 'Matteo Dagasso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 85 AND nome = 'John Yeboah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 85 AND nome = 'John Yeboah';

-- ---- Frosinone (Clube, Itália) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(86, 'Frosinone', 'https://upload.wikimedia.org/wikipedia/en/0/0b/Frosinone_Calcio_logo.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD200' WHERE id_time_real = 86;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 86;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(86, 'Lorenzo Palmisani', 'GOL', 70),
(86, 'Sebastiano Desplanches', 'GOL', 68),
(86, 'Anthony Oyono', 'LD', 70),
(86, 'Aleksa Terzić', 'LE', 72),
(86, 'Kevin Akpoguma', 'ZAG', 72),
(86, 'Gabriele Calvani', 'ZAG', 70),
(86, 'Ilario Monterisi', 'ZAG', 70),
(86, 'Romano Schmid', 'MAT', 75),
(86, 'Florian Grillitsch', 'VOL', 74),
(86, 'Giacomo Calò', 'VOL', 72),
(86, 'Patrizio Masini', 'MC', 71),
(86, 'Luis Hasa', 'MC', 70),
(86, 'Farès Ghedjemis', 'PD', 73),
(86, 'Tomas Bobcek', 'ATA', 71),
(86, 'Giorgi Kvernadze', 'PE', 71),
(86, 'Antonio Raimondo', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 86 AND nome = 'Anthony Oyono';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 86 AND nome = 'Anthony Oyono';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 86 AND nome = 'Aleksa Terzić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 86 AND nome = 'Aleksa Terzić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 86 AND nome = 'Kevin Akpoguma';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 86 AND nome = 'Kevin Akpoguma';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 86 AND nome = 'Gabriele Calvani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 86 AND nome = 'Ilario Monterisi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 86 AND nome = 'Romano Schmid';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 86 AND nome = 'Romano Schmid';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 86 AND nome = 'Florian Grillitsch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 86 AND nome = 'Florian Grillitsch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 86 AND nome = 'Giacomo Calò';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 86 AND nome = 'Patrizio Masini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 86 AND nome = 'Luis Hasa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 86 AND nome = 'Farès Ghedjemis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 86 AND nome = 'Farès Ghedjemis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 86 AND nome = 'Giorgi Kvernadze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 86 AND nome = 'Giorgi Kvernadze';

-- ---- Monza (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(87, 'Monza', 'https://upload.wikimedia.org/wikipedia/en/a/a7/AC_Monza_logo_%282021%29.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E2001A' WHERE id_time_real = 87;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 87;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(87, 'Noel Törnqvist', 'GOL', 70),
(87, 'Demba Thiam', 'GOL', 70),
(87, 'Samuele Birindelli', 'LD', 72),
(87, 'Ricardo Mangas', 'LE', 72),
(87, 'Jan Ziolkowski', 'ZAG', 73),
(87, 'Andrea Carboni', 'ZAG', 72),
(87, 'Lorenzo Lucchesi', 'ZAG', 70),
(87, 'Matteo Pessina', 'MC', 75),
(87, 'Michael Folorunsho', 'MC', 74),
(87, 'Andrea Colpani', 'MAT', 74),
(87, 'Ebenezer Akinsanmiro', 'MC', 72),
(87, 'Cyril Ngonge', 'PD', 74),
(87, 'Exequiel Zeballos', 'PD', 72),
(87, 'Patrick Cutrone', 'ATA', 72),
(87, 'Dany Mota', 'ATA', 71),
(87, 'Idrissa Touré', 'PD', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 87 AND nome = 'Samuele Birindelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 87 AND nome = 'Samuele Birindelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 87 AND nome = 'Ricardo Mangas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 87 AND nome = 'Andrea Carboni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 87 AND nome = 'Matteo Pessina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 87 AND nome = 'Matteo Pessina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 87 AND nome = 'Michael Folorunsho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 87 AND nome = 'Andrea Colpani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 87 AND nome = 'Andrea Colpani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 87 AND nome = 'Ebenezer Akinsanmiro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 87 AND nome = 'Cyril Ngonge';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 87 AND nome = 'Exequiel Zeballos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 87 AND nome = 'Exequiel Zeballos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 87 AND nome = 'Dany Mota';

-- ---- Lecce (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(88, 'Lecce', 'https://upload.wikimedia.org/wikipedia/en/2/23/US_Lecce_crest.svg', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#FFD200' WHERE id_time_real = 88;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Serie A') WHERE id_time_real = 88;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(88, 'Wladimiro Falcone', 'GOL', 77),
(88, 'Marco Bleve', 'GOL', 66),
(88, 'Danilo Veiga', 'LD', 72),
(88, 'Antonino Gallo', 'LE', 74),
(88, 'Gaspar', 'ZAG', 74),
(88, 'Tiago Gabriel', 'ZAG', 73),
(88, 'Jamil Siebert', 'ZAG', 72),
(88, 'Ivan Ilić', 'MC', 75),
(88, 'Lassana Coulibaly', 'MC', 73),
(88, 'Medon Berisha', 'MC', 72),
(88, 'Youssef Maleh', 'MC', 71),
(88, 'Santiago Pierotti', 'PD', 73),
(88, 'Willem Geubbels', 'ATA', 72),
(88, 'Nikola Stulic', 'ATA', 71),
(88, 'Joël Monteiro', 'PE', 70),
(88, 'Konan N’Dri', 'PD', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 88 AND nome = 'Antonino Gallo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 88 AND nome = 'Ivan Ilić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 88 AND nome = 'Ivan Ilić';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 88 AND nome = 'Lassana Coulibaly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 88 AND nome = 'Lassana Coulibaly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 88 AND nome = 'Medon Berisha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 88 AND nome = 'Youssef Maleh';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 88 AND nome = 'Santiago Pierotti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 88 AND nome = 'Santiago Pierotti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 88 AND nome = 'Willem Geubbels';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 88 AND nome = 'Willem Geubbels';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 88 AND nome = 'Joël Monteiro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 88 AND nome = 'Konan N’Dri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 88 AND nome = 'Konan N’Dri';

-- ---- Monaco (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(89, 'Monaco', 'https://upload.wikimedia.org/wikipedia/en/c/cf/LogoASMonacoFC2021.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E30613' WHERE id_time_real = 89;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 89;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(89, 'Philipp Köhn', 'GOL', 77),
(89, 'Lukas Hradecky', 'GOL', 78),
(89, 'Vanderson', 'LD', 80),
(89, 'Nazinho', 'LE', 74),
(89, 'Mohammed Salisu', 'ZAG', 78),
(89, 'Christian Mawissa', 'ZAG', 76),
(89, 'Eric Dier', 'ZAG', 77),
(89, 'Lamine Camara', 'MC', 80),
(89, 'Denis Zakaria', 'VOL', 81),
(89, 'Aleksandr Golovin', 'MAT', 80),
(89, 'Mamadou Coulibaly', 'MC', 75),
(89, 'Takumi Minamino', 'PE', 78),
(89, 'Folarin Balogun', 'ATA', 80),
(89, 'Ansu Fati', 'PE', 77),
(89, 'Matthis Abline', 'ATA', 77),
(89, 'Mika Biereth', 'ATA', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 89 AND nome = 'Vanderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 89 AND nome = 'Nazinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 89 AND nome = 'Christian Mawissa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 89 AND nome = 'Christian Mawissa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 89 AND nome = 'Eric Dier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 89 AND nome = 'Eric Dier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 89 AND nome = 'Lamine Camara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 89 AND nome = 'Lamine Camara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 89 AND nome = 'Denis Zakaria';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 89 AND nome = 'Denis Zakaria';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 89 AND nome = 'Aleksandr Golovin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 89 AND nome = 'Aleksandr Golovin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 89 AND nome = 'Mamadou Coulibaly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 89 AND nome = 'Takumi Minamino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 89 AND nome = 'Takumi Minamino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 89 AND nome = 'Ansu Fati';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 89 AND nome = 'Ansu Fati';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 89 AND nome = 'Matthis Abline';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 89 AND nome = 'Matthis Abline';

-- ---- Strasbourg (Clube, França) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(90, 'Strasbourg', 'https://upload.wikimedia.org/wikipedia/en/8/80/Racing_Club_de_Strasbourg_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#009FE3' WHERE id_time_real = 90;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 90;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(90, 'Filip Jørgensen', 'GOL', 77),
(90, 'Milosz Piekutowski', 'GOL', 64),
(90, 'Lucas Høgsberg', 'ZAG', 74),
(90, 'Oso', 'LE', 74),
(90, 'Ismaël Doukouré', 'ZAG', 77),
(90, 'Karim Coulibaly', 'ZAG', 74),
(90, 'Jeyland Mitchell', 'ZAG', 72),
(90, 'Dário Essugo', 'VOL', 76),
(90, 'Samir El Mourabet', 'MC', 75),
(90, 'Giovanni Reyna', 'MAT', 76),
(90, 'Pape Demba Diop', 'MC', 73),
(90, 'Joaquín Panichelli', 'ATA', 79),
(90, 'Sebastian Nanasi', 'PE', 77),
(90, 'Martial Godo', 'PE', 76),
(90, 'Conrad Harder', 'ATA', 74),
(90, 'Gessime Yassine', 'PD', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 90 AND nome = 'Lucas Høgsberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 90 AND nome = 'Lucas Høgsberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 90 AND nome = 'Oso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 90 AND nome = 'Ismaël Doukouré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 90 AND nome = 'Ismaël Doukouré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 90 AND nome = 'Karim Coulibaly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 90 AND nome = 'Jeyland Mitchell';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 90 AND nome = 'Dário Essugo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 90 AND nome = 'Samir El Mourabet';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 90 AND nome = 'Giovanni Reyna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 90 AND nome = 'Giovanni Reyna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 90 AND nome = 'Pape Demba Diop';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 90 AND nome = 'Sebastian Nanasi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 90 AND nome = 'Martial Godo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 90 AND nome = 'Martial Godo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 90 AND nome = 'Gessime Yassine';

-- ---- Lyon (Clube, França) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(91, 'Lyon', 'https://upload.wikimedia.org/wikipedia/en/1/1c/Olympique_Lyonnais_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 91;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 91;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(91, 'Dominik Greif', 'GOL', 78),
(91, 'Rémy Descamps', 'GOL', 72),
(91, 'Zachary Athekame', 'LD', 75),
(91, 'Nicolás Tagliafico', 'LE', 79),
(91, 'Moussa Niakhaté', 'ZAG', 79),
(91, 'Ruben Kluivert', 'ZAG', 75),
(91, 'Clinton Mata', 'ZAG', 76),
(91, 'Corentin Tolisso', 'MC', 79),
(91, 'Tyler Morton', 'VOL', 77),
(91, 'Pavel Sulc', 'MAT', 79),
(91, 'Tanner Tessmann', 'VOL', 76),
(91, 'Mads Bidstrup', 'MC', 75),
(91, 'Loïs Openda', 'ATA', 80),
(91, 'Ernest Nuamah', 'PD', 76),
(91, 'Keito Nakamura', 'PE', 77),
(91, 'Noah Nartey', 'MAT', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 91 AND nome = 'Zachary Athekame';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 91 AND nome = 'Zachary Athekame';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 91 AND nome = 'Nicolás Tagliafico';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 91 AND nome = 'Nicolás Tagliafico';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 91 AND nome = 'Moussa Niakhaté';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 91 AND nome = 'Ruben Kluivert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 91 AND nome = 'Ruben Kluivert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 91 AND nome = 'Clinton Mata';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 91 AND nome = 'Corentin Tolisso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 91 AND nome = 'Corentin Tolisso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 91 AND nome = 'Tyler Morton';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 91 AND nome = 'Pavel Sulc';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 91 AND nome = 'Pavel Sulc';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 91 AND nome = 'Tanner Tessmann';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 91 AND nome = 'Mads Bidstrup';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 91 AND nome = 'Loïs Openda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 91 AND nome = 'Ernest Nuamah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 91 AND nome = 'Ernest Nuamah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 91 AND nome = 'Keito Nakamura';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 91 AND nome = 'Noah Nartey';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 91 AND nome = 'Noah Nartey';

-- ---- Rennes (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(92, 'Rennes', 'https://upload.wikimedia.org/wikipedia/en/9/9e/Stade_Rennais_FC.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E13327' WHERE id_time_real = 92;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 92;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(92, 'Brice Samba', 'GOL', 79),
(92, 'Nicolas Lemaître', 'GOL', 66),
(92, 'Przemyslaw Frankowski', 'LD', 77),
(92, 'Quentin Merlin', 'LE', 77),
(92, 'Charlie Cresswell', 'ZAG', 77),
(92, 'Anthony Rouault', 'ZAG', 76),
(92, 'Abdelhamid Ait Boudlal', 'ZAG', 74),
(92, 'Valentin Rongier', 'MC', 79),
(92, 'Mahdi Camara', 'MC', 77),
(92, 'Sebastian Szymański', 'MAT', 79),
(92, 'Djaoui Cissé', 'MC', 75),
(92, 'Estéban Lepaul', 'ATA', 79),
(92, 'Ludovic Blas', 'PD', 78),
(92, 'Mousa Al-Tamari', 'PD', 77),
(92, 'Eliezer Mayenda', 'ATA', 74),
(92, 'Boulaye Dia', 'ATA', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 92 AND nome = 'Przemyslaw Frankowski';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 92 AND nome = 'Quentin Merlin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 92 AND nome = 'Anthony Rouault';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 92 AND nome = 'Valentin Rongier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 92 AND nome = 'Mahdi Camara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 92 AND nome = 'Mahdi Camara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 92 AND nome = 'Sebastian Szymański';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 92 AND nome = 'Sebastian Szymański';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 92 AND nome = 'Djaoui Cissé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 92 AND nome = 'Ludovic Blas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 92 AND nome = 'Mousa Al-Tamari';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 92 AND nome = 'Eliezer Mayenda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 92 AND nome = 'Eliezer Mayenda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 92 AND nome = 'Boulaye Dia';

-- ---- Lille (Clube, França) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(93, 'Lille', 'https://upload.wikimedia.org/wikipedia/en/3/3f/Lille_OSC_2018_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#E01E13' WHERE id_time_real = 93;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 93;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(93, 'Berke Özer', 'GOL', 78),
(93, 'Orlando Gill', 'GOL', 74),
(93, 'Tiago Santos', 'LD', 76),
(93, 'Romain Perraud', 'LE', 76),
(93, 'Alexsandro', 'ZAG', 79),
(93, 'Nathan Ngoy', 'ZAG', 77),
(93, 'Calvin Verdonk', 'LE', 74),
(93, 'Hákon Arnar Haraldsson', 'MAT', 80),
(93, 'Benjamin André', 'VOL', 78),
(93, 'Nabil Bentaleb', 'VOL', 77),
(93, 'Ngal''ayel Mukau', 'VOL', 74),
(93, 'Maurits Kjærgaard', 'MC', 74),
(93, 'Dilane Bakwa', 'PD', 79),
(93, 'Ayase Ueda', 'ATA', 77),
(93, 'Hamza Igamane', 'ATA', 76),
(93, 'Osame Sahraoui', 'PE', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 93 AND nome = 'Tiago Santos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 93 AND nome = 'Nathan Ngoy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 93 AND nome = 'Calvin Verdonk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 93 AND nome = 'Calvin Verdonk';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 93 AND nome = 'Hákon Arnar Haraldsson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 93 AND nome = 'Hákon Arnar Haraldsson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 93 AND nome = 'Benjamin André';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 93 AND nome = 'Nabil Bentaleb';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 93 AND nome = 'Ngal''ayel Mukau';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 93 AND nome = 'Maurits Kjærgaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 93 AND nome = 'Dilane Bakwa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 93 AND nome = 'Hamza Igamane';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 93 AND nome = 'Hamza Igamane';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 93 AND nome = 'Osame Sahraoui';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 93 AND nome = 'Osame Sahraoui';

-- ---- Lens (Clube, França) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(94, 'Lens', 'https://upload.wikimedia.org/wikipedia/en/c/cc/RC_Lens_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD700' WHERE id_time_real = 94;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 94;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(94, 'Robin Risser', 'GOL', 77),
(94, 'Mathieu Gorgelin', 'GOL', 68),
(94, 'Saud Abdulhamid', 'LD', 76),
(94, 'Matthieu Udol', 'LE', 75),
(94, 'Jean-Clair Todibo', 'ZAG', 80),
(94, 'Ismaëlo Ganiou', 'ZAG', 76),
(94, 'Samson Baidoo', 'ZAG', 76),
(94, 'Amadou Haidara', 'MC', 77),
(94, 'Michaël Cuisance', 'MC', 76),
(94, 'Yacine Titraoui', 'MC', 74),
(94, 'Andrija Bulatovic', 'MC', 70),
(94, 'Odsonne Édouard', 'ATA', 77),
(94, 'Florian Thauvin', 'PD', 79),
(94, 'Franjo Ivanović', 'ATA', 75),
(94, 'Abdallah Sima', 'PE', 75),
(94, 'Michal Skoras', 'PE', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 94 AND nome = 'Saud Abdulhamid';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 94 AND nome = 'Matthieu Udol';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 94 AND nome = 'Matthieu Udol';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 94 AND nome = 'Ismaëlo Ganiou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 94 AND nome = 'Amadou Haidara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 94 AND nome = 'Michaël Cuisance';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 94 AND nome = 'Yacine Titraoui';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 94 AND nome = 'Andrija Bulatovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 94 AND nome = 'Florian Thauvin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 94 AND nome = 'Florian Thauvin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 94 AND nome = 'Franjo Ivanović';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 94 AND nome = 'Abdallah Sima';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 94 AND nome = 'Abdallah Sima';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 94 AND nome = 'Michal Skoras';

-- ---- Paris FC (Clube, França) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(95, 'Paris FC', 'https://upload.wikimedia.org/wikipedia/commons/f/f3/Paris_FCLogo_11-24.png', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#1A2D5A' WHERE id_time_real = 95;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 95;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(95, 'Kevin Trapp', 'GOL', 78),
(95, 'Obed Nkambadio', 'GOL', 72),
(95, 'Hamari Traoré', 'LD', 73),
(95, 'Nhoa Sangui', 'LE', 72),
(95, 'Otávio', 'ZAG', 75),
(95, 'Diego Coppola', 'ZAG', 75),
(95, 'Moustapha Mbow', 'ZAG', 74),
(95, 'Maxime Lopez', 'VOL', 77),
(95, 'Pierre Lees-Melou', 'VOL', 76),
(95, 'Pablo Pagis', 'MAT', 75),
(95, 'Patrick Zabi', 'MC', 72),
(95, 'Ilan Kebbal', 'PD', 77),
(95, 'Moses Simon', 'PE', 77),
(95, 'Jonathan Ikoné', 'PD', 75),
(95, 'Lassine Sinayoko', 'ATA', 76),
(95, 'Jean-Philippe Krasso', 'ATA', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 95 AND nome = 'Hamari Traoré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 95 AND nome = 'Hamari Traoré';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 95 AND nome = 'Otávio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 95 AND nome = 'Maxime Lopez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 95 AND nome = 'Pierre Lees-Melou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 95 AND nome = 'Pablo Pagis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 95 AND nome = 'Pablo Pagis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 95 AND nome = 'Patrick Zabi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 95 AND nome = 'Ilan Kebbal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 95 AND nome = 'Ilan Kebbal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 95 AND nome = 'Moses Simon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 95 AND nome = 'Moses Simon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 95 AND nome = 'Jonathan Ikoné';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 95 AND nome = 'Jonathan Ikoné';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 95 AND nome = 'Lassine Sinayoko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 95 AND nome = 'Lassine Sinayoko';

-- ---- Olympique de Marseille (Clube, França) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(96, 'Olympique de Marseille', 'https://upload.wikimedia.org/wikipedia/commons/4/4f/Olympique_de_Marseille_2026_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 96;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 96;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(96, 'Jeffrey de Lange', 'GOL', 75),
(96, 'Théo Vermot', 'GOL', 66),
(96, 'Timothy Weah', 'LD', 78),
(96, 'Emerson', 'LE', 77),
(96, 'Nayef Aguerd', 'ZAG', 80),
(96, 'CJ Egan-Riley', 'ZAG', 75),
(96, 'Derek Cornelius', 'ZAG', 75),
(96, 'Pierre-Emile Højbjerg', 'VOL', 81),
(96, 'Angel Gomes', 'MAT', 78),
(96, 'Geoffrey Kondogbia', 'VOL', 77),
(96, 'Himad Abdelli', 'MC', 75),
(96, 'Tochukwu Nnadi', 'VOL', 74),
(96, 'Amine Gouiri', 'ATA', 81),
(96, 'Igor Paixão', 'PE', 80),
(96, 'Amine Harit', 'PD', 77),
(96, 'Neal Maupay', 'ATA', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 96 AND nome = 'Timothy Weah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 96 AND nome = 'Emerson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 96 AND nome = 'Emerson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 96 AND nome = 'CJ Egan-Riley';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 96 AND nome = 'CJ Egan-Riley';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 96 AND nome = 'Derek Cornelius';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 96 AND nome = 'Pierre-Emile Højbjerg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 96 AND nome = 'Angel Gomes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 96 AND nome = 'Angel Gomes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 96 AND nome = 'Geoffrey Kondogbia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 96 AND nome = 'Geoffrey Kondogbia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 96 AND nome = 'Himad Abdelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 96 AND nome = 'Himad Abdelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 96 AND nome = 'Tochukwu Nnadi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 96 AND nome = 'Amine Gouiri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 96 AND nome = 'Igor Paixão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 96 AND nome = 'Igor Paixão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 96 AND nome = 'Amine Harit';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 96 AND nome = 'Amine Harit';

-- ---- Nice (Clube, França) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(97, 'Nice', 'https://upload.wikimedia.org/wikipedia/en/2/2e/OGC_Nice_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C8102E' WHERE id_time_real = 97;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 97;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(97, 'Yehvann Diouf', 'GOL', 77),
(97, 'Teddy Boulhendi', 'GOL', 66),
(97, 'Jonathan Clauss', 'LD', 77),
(97, 'Ali Abdi', 'LE', 73),
(97, 'Moïse Bombito', 'ZAG', 77),
(97, 'Youssouf Ndayishimiye', 'ZAG', 76),
(97, 'Antoine Mendy', 'ZAG', 74),
(97, 'Hicham Boudaoui', 'MC', 77),
(97, 'Morgan Sanson', 'MC', 75),
(97, 'Salis Abdul Samed', 'VOL', 74),
(97, 'Laurent Abergel', 'VOL', 73),
(97, 'Mohamed Amoura', 'PE', 77),
(97, 'Sofiane Diop', 'PE', 78),
(97, 'Elye Wahi', 'ATA', 75),
(97, 'Gauthier Hein', 'PD', 74),
(97, 'Nathan Ngoumou', 'PD', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 97 AND nome = 'Jonathan Clauss';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 97 AND nome = 'Ali Abdi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 97 AND nome = 'Ali Abdi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 97 AND nome = 'Youssouf Ndayishimiye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 97 AND nome = 'Antoine Mendy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 97 AND nome = 'Hicham Boudaoui';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 97 AND nome = 'Morgan Sanson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 97 AND nome = 'Morgan Sanson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 97 AND nome = 'Salis Abdul Samed';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 97 AND nome = 'Laurent Abergel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 97 AND nome = 'Mohamed Amoura';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 97 AND nome = 'Mohamed Amoura';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 97 AND nome = 'Sofiane Diop';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 97 AND nome = 'Sofiane Diop';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 97 AND nome = 'Gauthier Hein';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 97 AND nome = 'Gauthier Hein';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 97 AND nome = 'Nathan Ngoumou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 97 AND nome = 'Nathan Ngoumou';

-- ---- Toulouse (Clube, França) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(98, 'Toulouse', 'https://upload.wikimedia.org/wikipedia/en/6/63/Toulouse_FC_2018_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#5B2A86' WHERE id_time_real = 98;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 98;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(98, 'Guillaume Restes', 'GOL', 77),
(98, 'Mathys Niflore', 'GOL', 64),
(98, 'Rafik Messali', 'LD', 70),
(98, 'Christ Tapé', 'LE', 70),
(98, 'Mark McKenzie', 'ZAG', 76),
(98, 'Rasmus Nicolaisen', 'ZAG', 75),
(98, 'David Odogu', 'ZAG', 72),
(98, 'Cristian Cásseres Jr.', 'MC', 76),
(98, 'Niklas Schmidt', 'MC', 73),
(98, 'Niko Sigur', 'VOL', 73),
(98, 'Mathis Amougou', 'MC', 71),
(98, 'Abu Francis', 'MC', 72),
(98, 'Aron Dønnum', 'PD', 75),
(98, 'Santiago Hidalgo', 'ATA', 72),
(98, 'Casper Tengstedt', 'ATA', 72),
(98, 'Jacen Russell-Rowe', 'ATA', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 98 AND nome = 'Rafik Messali';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 98 AND nome = 'Christ Tapé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 98 AND nome = 'Christ Tapé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 98 AND nome = 'Cristian Cásseres Jr.';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 98 AND nome = 'Cristian Cásseres Jr.';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 98 AND nome = 'Niklas Schmidt';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 98 AND nome = 'Niko Sigur';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 98 AND nome = 'Mathis Amougou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 98 AND nome = 'Abu Francis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 98 AND nome = 'Abu Francis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 98 AND nome = 'Aron Dønnum';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 98 AND nome = 'Santiago Hidalgo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 98 AND nome = 'Casper Tengstedt';

-- ---- Lorient (Clube, França) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(99, 'Lorient', 'https://upload.wikimedia.org/wikipedia/en/4/4c/FC_Lorient_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F58220' WHERE id_time_real = 99;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 99;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(99, 'Yvon Mvogo', 'GOL', 74),
(99, 'Bingourou Kamara', 'GOL', 68),
(99, 'Alec Georgen', 'LD', 69),
(99, 'Arsène Kouassi', 'LE', 72),
(99, 'Montassar Talbi', 'ZAG', 75),
(99, 'Formose Mendy', 'ZAG', 70),
(99, 'Nathaniel Adjei', 'ZAG', 70),
(99, 'Arthur Avom', 'MC', 73),
(99, 'Noah Cadiou', 'MC', 72),
(99, 'Jean-Victor Makengo', 'MAT', 73),
(99, 'Noah Mbamba', 'MC', 68),
(99, 'Théo Le Bris', 'PD', 72),
(99, 'Aiyegun Tosin', 'ATA', 72),
(99, 'Panos Katseris', 'PD', 70),
(99, 'Isak Jensen', 'PE', 70),
(99, 'Mohamed Bamba', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 99 AND nome = 'Alec Georgen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 99 AND nome = 'Arsène Kouassi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 99 AND nome = 'Formose Mendy';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 99 AND nome = 'Arthur Avom';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 99 AND nome = 'Arthur Avom';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 99 AND nome = 'Noah Cadiou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 99 AND nome = 'Noah Cadiou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 99 AND nome = 'Jean-Victor Makengo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 99 AND nome = 'Noah Mbamba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 99 AND nome = 'Noah Mbamba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 99 AND nome = 'Théo Le Bris';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 99 AND nome = 'Aiyegun Tosin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 99 AND nome = 'Aiyegun Tosin';

-- ---- Auxerre (Clube, França) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(100, 'Auxerre', 'https://upload.wikimedia.org/wikipedia/en/5/51/AJAuxerreLogo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 100;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 100;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(100, 'Mamadou Diop', 'GOL', 72),
(100, 'Paul Nardi', 'GOL', 71),
(100, 'Marvin Senaya', 'LD', 72),
(100, 'Fredrik Oppegård', 'LE', 70),
(100, 'Clément Akpa', 'ZAG', 74),
(100, 'Axel Tuanzebe', 'ZAG', 74),
(100, 'Sinaly Diomandé', 'ZAG', 73),
(100, 'Kévin Danois', 'MC', 75),
(100, 'Romain Faivre', 'MAT', 75),
(100, 'Arthur Piedfort', 'VOL', 70),
(100, 'Pierre Ekwah', 'VOL', 71),
(100, 'Assane Dioussé', 'VOL', 71),
(100, 'Cameron Archer', 'ATA', 74),
(100, 'Danny Namaso', 'PE', 74),
(100, 'Rémy Labeau Lascary', 'ATA', 72),
(100, 'Aristide Zossou', 'PE', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Marvin Senaya';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 100 AND nome = 'Marvin Senaya';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 100 AND nome = 'Fredrik Oppegård';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 100 AND nome = 'Clément Akpa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Axel Tuanzebe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Sinaly Diomandé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 100 AND nome = 'Kévin Danois';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Romain Faivre';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 100 AND nome = 'Romain Faivre';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 100 AND nome = 'Arthur Piedfort';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 100 AND nome = 'Pierre Ekwah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 100 AND nome = 'Pierre Ekwah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 100 AND nome = 'Assane Dioussé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Cameron Archer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 100 AND nome = 'Danny Namaso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 100 AND nome = 'Danny Namaso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Rémy Labeau Lascary';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 100 AND nome = 'Rémy Labeau Lascary';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 100 AND nome = 'Aristide Zossou';

-- ---- Brest (Clube, França) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(101, 'Brest', 'https://upload.wikimedia.org/wikipedia/en/0/05/Stade_Brestois_29_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E30613' WHERE id_time_real = 101;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 101;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(101, 'Egil Selvik', 'GOL', 72),
(101, 'Mathieu Patouillet', 'GOL', 64),
(101, 'Kenny Lala', 'LD', 74),
(101, 'Bradley Locko', 'LE', 74),
(101, 'Brendan Chardonnet', 'ZAG', 75),
(101, 'Raphaël Le Guen', 'ZAG', 72),
(101, 'Gautier Lloris', 'ZAG', 72),
(101, 'Hugo Magnetti', 'MC', 76),
(101, 'Kamory Doumbia', 'MAT', 76),
(101, 'Joris Chotard', 'VOL', 74),
(101, 'Lucas Tousart', 'MC', 74),
(101, 'Mamady Diambou', 'VOL', 70),
(101, 'Ludovic Ajorque', 'ATA', 76),
(101, 'Mama Baldé', 'ATA', 74),
(101, 'Giovani Versini', 'PD', 70),
(101, 'Pathé Mboup', 'PE', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 101 AND nome = 'Kenny Lala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 101 AND nome = 'Bradley Locko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 101 AND nome = 'Raphaël Le Guen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 101 AND nome = 'Hugo Magnetti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 101 AND nome = 'Kamory Doumbia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 101 AND nome = 'Kamory Doumbia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 101 AND nome = 'Joris Chotard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 101 AND nome = 'Lucas Tousart';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 101 AND nome = 'Lucas Tousart';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 101 AND nome = 'Mamady Diambou';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 101 AND nome = 'Mama Baldé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 101 AND nome = 'Mama Baldé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 101 AND nome = 'Giovani Versini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 101 AND nome = 'Giovani Versini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 101 AND nome = 'Pathé Mboup';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 101 AND nome = 'Pathé Mboup';

-- ---- Angers (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(102, 'Angers', 'https://upload.wikimedia.org/wikipedia/commons/f/f6/Angers_Sporting_Club_de_l%27Ouest_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 102;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 102;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(102, 'Anthony Lopes', 'GOL', 74),
(102, 'Melvin Zinga', 'GOL', 64),
(102, 'Carlens Arcus', 'LD', 72),
(102, 'Joseph Kalulu', 'LE', 68),
(102, 'Jordan Lefort', 'ZAG', 72),
(102, 'Ousmane Camara', 'ZAG', 72),
(102, 'Emmanuel Biumla', 'ZAG', 69),
(102, 'Haris Belkebla', 'MC', 73),
(102, 'Branco van den Boomen', 'MC', 73),
(102, 'Yassin Belkhdim', 'MC', 72),
(102, 'Louis Mouton', 'MAT', 71),
(102, 'Amine Sbaï', 'PE', 73),
(102, 'Prosper Peter', 'ATA', 70),
(102, 'Jim Allevinah', 'PD', 71),
(102, 'Amine El Ouazzani', 'ATA', 71),
(102, 'Anthony Bermont', 'PE', 68);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 102 AND nome = 'Carlens Arcus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 102 AND nome = 'Joseph Kalulu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 102 AND nome = 'Jordan Lefort';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 102 AND nome = 'Ousmane Camara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 102 AND nome = 'Haris Belkebla';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 102 AND nome = 'Branco van den Boomen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 102 AND nome = 'Yassin Belkhdim';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 102 AND nome = 'Louis Mouton';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 102 AND nome = 'Amine Sbaï';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 102 AND nome = 'Jim Allevinah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 102 AND nome = 'Amine El Ouazzani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 102 AND nome = 'Anthony Bermont';

-- ---- Le Havre (Clube, França) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(103, 'Le Havre', 'https://upload.wikimedia.org/wikipedia/en/f/fc/Le_Havre_AC_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#80BFFF' WHERE id_time_real = 103;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 103;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(103, 'Arnaud Bodart', 'GOL', 72),
(103, 'Gauthier Gallon', 'GOL', 70),
(103, 'Elias Jelert', 'LD', 72),
(103, 'Enzo Koffi', 'LE', 66),
(103, 'Ayumu Seko', 'ZAG', 72),
(103, 'Ahmed Touba', 'ZAG', 72),
(103, 'Stephan Zagadou', 'ZAG', 66),
(103, 'Rassoul Ndiaye', 'MC', 72),
(103, 'Junior Mwanga', 'VOL', 71),
(103, 'Amir Richardson', 'MC', 71),
(103, 'Simon Ebonog', 'MC', 70),
(103, 'Josh Maja', 'ATA', 72),
(103, 'Rayan Fofana', 'ATA', 68),
(103, 'Mbwana Samatta', 'ATA', 71),
(103, 'Felix Mambimbi', 'PE', 68),
(103, 'Kaito Mizuta', 'MAT', 67);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 103 AND nome = 'Elias Jelert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 103 AND nome = 'Enzo Koffi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 103 AND nome = 'Ayumu Seko';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 103 AND nome = 'Ahmed Touba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 103 AND nome = 'Rassoul Ndiaye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 103 AND nome = 'Rassoul Ndiaye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 103 AND nome = 'Junior Mwanga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 103 AND nome = 'Junior Mwanga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 103 AND nome = 'Rayan Fofana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 103 AND nome = 'Mbwana Samatta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 103 AND nome = 'Felix Mambimbi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 103 AND nome = 'Felix Mambimbi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 103 AND nome = 'Kaito Mizuta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 103 AND nome = 'Kaito Mizuta';

-- ---- Troyes (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(104, 'Troyes', 'https://upload.wikimedia.org/wikipedia/commons/a/a9/ESTAC_Troyes_Logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#0055A4' WHERE id_time_real = 104;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 104;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(104, 'Patrick Beach', 'GOL', 68),
(104, 'Hillel Konaté', 'GOL', 66),
(104, 'Yvann Titi', 'LD', 66),
(104, 'Ismaël Boura', 'LE', 70),
(104, 'Junior Diaz', 'ZAG', 70),
(104, 'Paolo Gozzi', 'ZAG', 68),
(104, 'Adrien Monfray', 'ZAG', 67),
(104, 'Antoine Mille', 'MC', 70),
(104, 'Mouhamed Diop', 'MC', 70),
(104, 'Dermane Karim', 'MAT', 69),
(104, 'Iron Gomis', 'MC', 67),
(104, 'Jérémy Le Douaron', 'ATA', 71),
(104, 'Hugo Picard', 'PE', 70),
(104, 'Merwan Ifnaoui', 'PD', 69),
(104, 'Timothé Nkada', 'ATA', 68),
(104, 'Renaud Ripart', 'ATA', 68);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 104 AND nome = 'Yvann Titi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 104 AND nome = 'Ismaël Boura';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 104 AND nome = 'Junior Diaz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 104 AND nome = 'Paolo Gozzi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 104 AND nome = 'Adrien Monfray';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 104 AND nome = 'Adrien Monfray';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 104 AND nome = 'Antoine Mille';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 104 AND nome = 'Mouhamed Diop';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 104 AND nome = 'Dermane Karim';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 104 AND nome = 'Iron Gomis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 104 AND nome = 'Iron Gomis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 104 AND nome = 'Jérémy Le Douaron';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 104 AND nome = 'Hugo Picard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 104 AND nome = 'Merwan Ifnaoui';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 104 AND nome = 'Timothé Nkada';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 104 AND nome = 'Timothé Nkada';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 104 AND nome = 'Renaud Ripart';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 104 AND nome = 'Renaud Ripart';

-- ---- Le Mans (Clube, França) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(105, 'Le Mans', 'https://upload.wikimedia.org/wikipedia/en/5/57/Le_Mans_FC_logo.svg', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#E30613' WHERE id_time_real = 105;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Ligue 1') WHERE id_time_real = 105;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(105, 'Nicolas Kocik', 'GOL', 66),
(105, 'Ewan Hatfout', 'GOL', 62),
(105, 'Djibril Sidibé', 'LD', 70),
(105, 'Lucas Calodat', 'LE', 66),
(105, 'Raúl Torrente', 'ZAG', 67),
(105, 'Noa Boissé', 'ZAG', 64),
(105, 'Harold Voyer', 'ZAG', 64),
(105, 'Adil Bourabaa', 'MC', 66),
(105, 'Lucas Bretelle', 'VOL', 64),
(105, 'Alexandre Lauray', 'VOL', 64),
(105, 'Edwin Quarshie', 'MC', 63),
(105, 'Habib Diallo', 'ATA', 71),
(105, 'Billal Brahimi', 'PD', 68),
(105, 'Louis Mafouta', 'ATA', 66),
(105, 'Dame Gueye', 'ATA', 65),
(105, 'Erwan Colas', 'PE', 63);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 105 AND nome = 'Djibril Sidibé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 105 AND nome = 'Djibril Sidibé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 105 AND nome = 'Lucas Calodat';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 105 AND nome = 'Noa Boissé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 105 AND nome = 'Harold Voyer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 105 AND nome = 'Lucas Bretelle';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 105 AND nome = 'Alexandre Lauray';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 105 AND nome = 'Edwin Quarshie';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 105 AND nome = 'Billal Brahimi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 105 AND nome = 'Billal Brahimi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 105 AND nome = 'Louis Mafouta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 105 AND nome = 'Louis Mafouta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 105 AND nome = 'Dame Gueye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 105 AND nome = 'Dame Gueye';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 105 AND nome = 'Erwan Colas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 105 AND nome = 'Erwan Colas';

-- ---- Borussia Dortmund (Clube, Alemanha) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(106, 'Borussia Dortmund', 'https://upload.wikimedia.org/wikipedia/commons/6/67/Borussia_Dortmund_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#FDE100' WHERE id_time_real = 106;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 106;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(106, 'Gregor Kobel', 'GOL', 87),
(106, 'Alexander Meyer', 'GOL', 72),
(106, 'Julian Ryerson', 'LD', 80),
(106, 'Daniel Svensson', 'LE', 78),
(106, 'Nico Schlotterbeck', 'ZAG', 84),
(106, 'Waldemar Anton', 'ZAG', 81),
(106, 'Ramy Bensebaini', 'ZAG', 78),
(106, 'Felix Nmecha', 'MC', 82),
(106, 'Jobe Bellingham', 'MC', 79),
(106, 'Marcel Sabitzer', 'MC', 79),
(106, 'Joey Veerman', 'MC', 79),
(106, 'Ethan Nwaneri', 'MAT', 79),
(106, 'Serhou Guirassy', 'ATA', 84),
(106, 'Maximilian Beier', 'ATA', 81),
(106, 'Fábio Silva', 'ATA', 77),
(106, 'Giannis Konstantelias', 'MAT', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 106 AND nome = 'Julian Ryerson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Julian Ryerson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Daniel Svensson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Nico Schlotterbeck';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 106 AND nome = 'Waldemar Anton';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 106 AND nome = 'Waldemar Anton';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Ramy Bensebaini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 106 AND nome = 'Felix Nmecha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 106 AND nome = 'Felix Nmecha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 106 AND nome = 'Jobe Bellingham';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 106 AND nome = 'Jobe Bellingham';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 106 AND nome = 'Marcel Sabitzer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 106 AND nome = 'Joey Veerman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 106 AND nome = 'Joey Veerman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 106 AND nome = 'Ethan Nwaneri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 106 AND nome = 'Ethan Nwaneri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 106 AND nome = 'Maximilian Beier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Maximilian Beier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Fábio Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 106 AND nome = 'Giannis Konstantelias';

-- ---- Bayer Leverkusen (Clube, Alemanha) -----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(107, 'Bayer Leverkusen', 'https://upload.wikimedia.org/wikipedia/en/5/59/Bayer_04_Leverkusen_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E32221' WHERE id_time_real = 107;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 107;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(107, 'Mark Flekken', 'GOL', 77),
(107, 'Janis Blaswich', 'GOL', 73),
(107, 'Guéla Doué', 'LD', 78),
(107, 'Miguel Gutiérrez', 'LE', 80),
(107, 'Jarell Quansah', 'ZAG', 80),
(107, 'Edmond Tapsoba', 'ZAG', 82),
(107, 'Loïc Badé', 'ZAG', 80),
(107, 'Malik Tillman', 'MAT', 81),
(107, 'Aleix García', 'MC', 82),
(107, 'Equi Fernández', 'VOL', 79),
(107, 'Robert Andrich', 'VOL', 79),
(107, 'Ibrahim Maza', 'MAT', 78),
(107, 'Patrik Schick', 'ATA', 82),
(107, 'Christian Kofane', 'ATA', 76),
(107, 'Moussa Diaby', 'PD', 80),
(107, 'Martin Terrier', 'PE', 79);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 107 AND nome = 'Guéla Doué';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 107 AND nome = 'Miguel Gutiérrez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 107 AND nome = 'Jarell Quansah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 107 AND nome = 'Malik Tillman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 107 AND nome = 'Malik Tillman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 107 AND nome = 'Aleix García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 107 AND nome = 'Aleix García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 107 AND nome = 'Equi Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 107 AND nome = 'Robert Andrich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 107 AND nome = 'Robert Andrich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 107 AND nome = 'Ibrahim Maza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 107 AND nome = 'Ibrahim Maza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 107 AND nome = 'Patrik Schick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 107 AND nome = 'Moussa Diaby';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 107 AND nome = 'Moussa Diaby';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 107 AND nome = 'Martin Terrier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 107 AND nome = 'Martin Terrier';

-- ---- RB Leipzig (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(108, 'RB Leipzig', 'https://upload.wikimedia.org/wikipedia/en/0/04/RB_Leipzig_2014_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 108;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 108;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(108, 'Maarten Vandevoordt', 'GOL', 77),
(108, 'Ørjan Nyland', 'GOL', 72),
(108, 'Ridle Baku', 'LD', 78),
(108, 'David Raum', 'LE', 81),
(108, 'Castello Lukeba', 'ZAG', 81),
(108, 'Willi Orbán', 'ZAG', 80),
(108, 'Maxime Estève', 'ZAG', 77),
(108, 'Christoph Baumgartner', 'MAT', 81),
(108, 'Nicolas Seiwald', 'VOL', 79),
(108, 'Neil El Aynaoui', 'MC', 78),
(108, 'Rocco Reitz', 'MC', 78),
(108, 'Assan Ouédraogo', 'MC', 76),
(108, 'Christopher Nkunku', 'ATA', 81),
(108, 'Antonio Nusa', 'PE', 79),
(108, 'Rômulo', 'ATA', 77),
(108, 'Johan Bakayoko', 'PD', 78);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 108 AND nome = 'Ridle Baku';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 108 AND nome = 'David Raum';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 108 AND nome = 'Willi Orbán';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 108 AND nome = 'Christoph Baumgartner';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 108 AND nome = 'Christoph Baumgartner';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 108 AND nome = 'Nicolas Seiwald';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 108 AND nome = 'Nicolas Seiwald';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 108 AND nome = 'Neil El Aynaoui';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 108 AND nome = 'Rocco Reitz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 108 AND nome = 'Rocco Reitz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 108 AND nome = 'Assan Ouédraogo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 108 AND nome = 'Christopher Nkunku';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 108 AND nome = 'Christopher Nkunku';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 108 AND nome = 'Antonio Nusa';

-- ---- Stuttgart (Clube, Alemanha) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(109, 'Stuttgart', 'https://upload.wikimedia.org/wikipedia/commons/e/eb/VfB_Stuttgart_1893_Logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 109;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 109;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(109, 'Dennis Seimen', 'GOL', 72),
(109, 'Fabian Bredlow', 'GOL', 72),
(109, 'Josha Vagnoman', 'LD', 76),
(109, 'Maximilian Mittelstädt', 'LE', 79),
(109, 'Jeff Chabot', 'ZAG', 78),
(109, 'Ramon Hendriks', 'ZAG', 76),
(109, 'Finn Jeltsch', 'ZAG', 75),
(109, 'Angelo Stiller', 'VOL', 82),
(109, 'Atakan Karazor', 'VOL', 77),
(109, 'Bilal El Khannouss', 'MAT', 78),
(109, 'Nikolas Nartey', 'MC', 74),
(109, 'Chris Führich', 'PE', 79),
(109, 'Deniz Undav', 'ATA', 81),
(109, 'Ermedin Demirovic', 'ATA', 80),
(109, 'Jamie Leweling', 'PD', 79),
(109, 'Tiago Tomás', 'PD', 76);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 109 AND nome = 'Josha Vagnoman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Josha Vagnoman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Maximilian Mittelstädt';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Ramon Hendriks';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 109 AND nome = 'Finn Jeltsch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 109 AND nome = 'Angelo Stiller';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 109 AND nome = 'Atakan Karazor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 109 AND nome = 'Bilal El Khannouss';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Bilal El Khannouss';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 109 AND nome = 'Nikolas Nartey';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 109 AND nome = 'Chris Führich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 109 AND nome = 'Chris Führich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 109 AND nome = 'Ermedin Demirovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Ermedin Demirovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Jamie Leweling';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 109 AND nome = 'Jamie Leweling';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 109 AND nome = 'Tiago Tomás';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 109 AND nome = 'Tiago Tomás';

-- ---- Eintracht Frankfurt (Clube, Alemanha) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(110, 'Eintracht Frankfurt', 'https://upload.wikimedia.org/wikipedia/en/7/7e/Eintracht_Frankfurt_crest.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 110;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 110;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(110, 'Noah Atubolu', 'GOL', 78),
(110, 'Kauã Santos', 'GOL', 72),
(110, 'Elias Baum', 'LD', 72),
(110, 'Keita Kosugi', 'LE', 70),
(110, 'Robin Koch', 'ZAG', 79),
(110, 'Nnamdi Collins', 'ZAG', 76),
(110, 'Lilian Brassier', 'ZAG', 75),
(110, 'Can Uzun', 'MAT', 80),
(110, 'Raphael Onyedika', 'VOL', 78),
(110, 'Mario Götze', 'MAT', 77),
(110, 'Farès Chaïbi', 'MAT', 77),
(110, 'Oscar Højlund', 'MC', 74),
(110, 'Jonathan Burkardt', 'ATA', 80),
(110, 'Ritsu Doan', 'PD', 79),
(110, 'Ansgar Knauff', 'PD', 77),
(110, 'Younes Ebnoutalib', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Elias Baum';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 110 AND nome = 'Elias Baum';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Keita Kosugi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 110 AND nome = 'Robin Koch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 110 AND nome = 'Nnamdi Collins';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Lilian Brassier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 110 AND nome = 'Can Uzun';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Can Uzun';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 110 AND nome = 'Raphael Onyedika';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 110 AND nome = 'Raphael Onyedika';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 110 AND nome = 'Mario Götze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Mario Götze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 110 AND nome = 'Farès Chaïbi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Farès Chaïbi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 110 AND nome = 'Oscar Højlund';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 110 AND nome = 'Ritsu Doan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Ansgar Knauff';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 110 AND nome = 'Younes Ebnoutalib';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 110 AND nome = 'Younes Ebnoutalib';

-- ---- Hoffenheim (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(111, 'Hoffenheim', 'https://upload.wikimedia.org/wikipedia/commons/e/e7/Logo_TSG_Hoffenheim.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#1961B5' WHERE id_time_real = 111;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 111;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(111, 'Oliver Baumann', 'GOL', 80),
(111, 'Luca Philipp', 'GOL', 66),
(111, 'Vladimír Coufal', 'LD', 76),
(111, 'Bernardo', 'LE', 74),
(111, 'Ozan Kabak', 'ZAG', 77),
(111, 'Albian Hajdari', 'ZAG', 76),
(111, 'Koki Machida', 'ZAG', 76),
(111, 'Leon Avdullahu', 'VOL', 77),
(111, 'Wouter Burger', 'VOL', 76),
(111, 'Bambasé Conté', 'MAT', 72),
(111, 'Cajetan Lenz', 'VOL', 71),
(111, 'Fisnik Asllani', 'ATA', 78),
(111, 'Andrej Kramaric', 'ATA', 79),
(111, 'Tim Lemperle', 'ATA', 75),
(111, 'Adam Hlozek', 'ATA', 75),
(111, 'Patrick Wimmer', 'PD', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 111 AND nome = 'Vladimír Coufal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 111 AND nome = 'Bernardo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 111 AND nome = 'Albian Hajdari';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 111 AND nome = 'Leon Avdullahu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 111 AND nome = 'Wouter Burger';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 111 AND nome = 'Bambasé Conté';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 111 AND nome = 'Bambasé Conté';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 111 AND nome = 'Cajetan Lenz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 111 AND nome = 'Fisnik Asllani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 111 AND nome = 'Andrej Kramaric';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 111 AND nome = 'Tim Lemperle';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 111 AND nome = 'Tim Lemperle';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 111 AND nome = 'Adam Hlozek';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 111 AND nome = 'Patrick Wimmer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 111 AND nome = 'Patrick Wimmer';

-- ---- Freiburg (Clube, Alemanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(112, 'Freiburg', 'https://upload.wikimedia.org/wikipedia/en/6/6d/SC_Freiburg_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E2001A' WHERE id_time_real = 112;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 112;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(112, 'Mio Backhaus', 'GOL', 76),
(112, 'Florian Müller', 'GOL', 72),
(112, 'Philipp Treu', 'LD', 76),
(112, 'Christian Günter', 'LE', 76),
(112, 'Philipp Lienhart', 'ZAG', 78),
(112, 'Matthias Ginter', 'ZAG', 78),
(112, 'Max Rosenfelder', 'ZAG', 74),
(112, 'Maximilian Eggestein', 'MC', 77),
(112, 'Yannik Engelhardt', 'VOL', 75),
(112, 'Patrick Osterhage', 'VOL', 75),
(112, 'Rihito Yamamoto', 'VOL', 72),
(112, 'Vincenzo Grifo', 'PE', 78),
(112, 'Igor Matanovic', 'ATA', 76),
(112, 'Yuito Suzuki', 'ATA', 76),
(112, 'Niklas Beste', 'PD', 76),
(112, 'Lucas Höler', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 112 AND nome = 'Philipp Treu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 112 AND nome = 'Philipp Treu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 112 AND nome = 'Christian Günter';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 112 AND nome = 'Philipp Lienhart';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 112 AND nome = 'Matthias Ginter';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 112 AND nome = 'Matthias Ginter';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 112 AND nome = 'Max Rosenfelder';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 112 AND nome = 'Maximilian Eggestein';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 112 AND nome = 'Patrick Osterhage';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 112 AND nome = 'Rihito Yamamoto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 112 AND nome = 'Vincenzo Grifo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 112 AND nome = 'Yuito Suzuki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 112 AND nome = 'Yuito Suzuki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 112 AND nome = 'Niklas Beste';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 112 AND nome = 'Lucas Höler';

-- ---- Köln (Clube, Alemanha) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(113, 'Köln', 'https://upload.wikimedia.org/wikipedia/commons/0/01/1._FC_Koeln_Logo_2014%E2%80%93.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 113;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 113;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(113, 'Marvin Schwäbe', 'GOL', 75),
(113, 'Ron-Robert Zieler', 'GOL', 70),
(113, 'Sebastian Sebulonsen', 'LD', 72),
(113, 'Gideon Mensah', 'LE', 72),
(113, 'Luka Lochoshvili', 'ZAG', 73),
(113, 'Joël Schmied', 'ZAG', 72),
(113, 'Rav van den Berg', 'ZAG', 70),
(113, 'Ellyes Skhiri', 'VOL', 76),
(113, 'Tom Krauß', 'VOL', 73),
(113, 'Ísak Jóhannesson', 'MC', 73),
(113, 'Paul Okon-Engstler', 'VOL', 68),
(113, 'Said El Mala', 'PE', 78),
(113, 'Luca Waldschmidt', 'ATA', 73),
(113, 'Ragnar Ache', 'ATA', 72),
(113, 'Linton Maina', 'PD', 73),
(113, 'Mikey Moore', 'PD', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 113 AND nome = 'Sebastian Sebulonsen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 113 AND nome = 'Gideon Mensah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 113 AND nome = 'Luka Lochoshvili';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 113 AND nome = 'Joël Schmied';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 113 AND nome = 'Rav van den Berg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 113 AND nome = 'Ellyes Skhiri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 113 AND nome = 'Tom Krauß';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 113 AND nome = 'Ísak Jóhannesson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 113 AND nome = 'Ísak Jóhannesson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 113 AND nome = 'Paul Okon-Engstler';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 113 AND nome = 'Said El Mala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 113 AND nome = 'Said El Mala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 113 AND nome = 'Luca Waldschmidt';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 113 AND nome = 'Ragnar Ache';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 113 AND nome = 'Linton Maina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 113 AND nome = 'Linton Maina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 113 AND nome = 'Mikey Moore';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 113 AND nome = 'Mikey Moore';

-- ---- Augsburg (Clube, Alemanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(114, 'Augsburg', 'https://upload.wikimedia.org/wikipedia/en/c/c5/FC_Augsburg_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#BA3733' WHERE id_time_real = 114;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 114;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(114, 'Finn Dahmen', 'GOL', 77),
(114, 'Nediljko Labrovic', 'GOL', 70),
(114, 'Marius Wolf', 'LD', 74),
(114, 'Hennes Behrens', 'LE', 70),
(114, 'Chrislain Matsima', 'ZAG', 76),
(114, 'Jeffrey Gouweleeuw', 'ZAG', 74),
(114, 'Noahkai Banks', 'ZAG', 72),
(114, 'Fabian Rieder', 'MAT', 76),
(114, 'Han-Noah Massengo', 'MC', 74),
(114, 'Alexis Claude-Maurice', 'MAT', 76),
(114, 'Robin Fellhauer', 'VOL', 72),
(114, 'Anton Kade', 'MAT', 74),
(114, 'Michael Gregoritsch', 'ATA', 74),
(114, 'Steve Mounié', 'ATA', 72),
(114, 'Mert Kömür', 'MAT', 70),
(114, 'Arijon Ibrahimovic', 'PE', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 114 AND nome = 'Marius Wolf';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 114 AND nome = 'Hennes Behrens';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 114 AND nome = 'Hennes Behrens';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 114 AND nome = 'Jeffrey Gouweleeuw';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 114 AND nome = 'Fabian Rieder';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 114 AND nome = 'Fabian Rieder';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 114 AND nome = 'Han-Noah Massengo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 114 AND nome = 'Alexis Claude-Maurice';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 114 AND nome = 'Alexis Claude-Maurice';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 114 AND nome = 'Robin Fellhauer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 114 AND nome = 'Anton Kade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 114 AND nome = 'Anton Kade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 114 AND nome = 'Mert Kömür';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 114 AND nome = 'Mert Kömür';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 114 AND nome = 'Arijon Ibrahimovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 114 AND nome = 'Arijon Ibrahimovic';

-- ---- Mainz 05 (Clube, Alemanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(115, 'Mainz 05', 'https://upload.wikimedia.org/wikipedia/commons/1/1b/1._FSV_Mainz_05_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#C3141E' WHERE id_time_real = 115;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 115;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(115, 'Robin Zentner', 'GOL', 76),
(115, 'Alexander Schwolow', 'GOL', 70),
(115, 'Anthony Caci', 'LD', 74),
(115, 'Phillipp Mwene', 'LE', 73),
(115, 'Stefan Posch', 'ZAG', 76),
(115, 'Dominik Kohr', 'ZAG', 75),
(115, 'Kacper Potulski', 'ZAG', 70),
(115, 'Kaishu Sano', 'VOL', 78),
(115, 'Nadiem Amiri', 'MAT', 79),
(115, 'Paul Nebel', 'MAT', 76),
(115, 'Jae-sung Lee', 'MAT', 74),
(115, 'Lennard Maloney', 'VOL', 72),
(115, 'Benedict Hollerbach', 'ATA', 75),
(115, 'Phillip Tietz', 'ATA', 74),
(115, 'Silas', 'PD', 73),
(115, 'Sheraldo Becker', 'PE', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 115 AND nome = 'Anthony Caci';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 115 AND nome = 'Phillipp Mwene';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 115 AND nome = 'Phillipp Mwene';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 115 AND nome = 'Stefan Posch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 115 AND nome = 'Dominik Kohr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 115 AND nome = 'Nadiem Amiri';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 115 AND nome = 'Paul Nebel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 115 AND nome = 'Paul Nebel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 115 AND nome = 'Jae-sung Lee';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 115 AND nome = 'Jae-sung Lee';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 115 AND nome = 'Lennard Maloney';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 115 AND nome = 'Benedict Hollerbach';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 115 AND nome = 'Benedict Hollerbach';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 115 AND nome = 'Silas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 115 AND nome = 'Sheraldo Becker';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 115 AND nome = 'Sheraldo Becker';

-- ---- Hamburger SV (Clube, Alemanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(116, 'Hamburger SV', 'https://upload.wikimedia.org/wikipedia/commons/f/f7/Hamburger_SV_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#F2F2F2' WHERE id_time_real = 116;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 116;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(116, 'Daniel Heuer Fernandes', 'GOL', 74),
(116, 'Sander Tangvik', 'GOL', 70),
(116, 'Zakaria El Ouahdi', 'LD', 73),
(116, 'Miro Muheim', 'LE', 73),
(116, 'Jordan Torunarigha', 'ZAG', 73),
(116, 'Nicolás Capaldo', 'ZAG', 74),
(116, 'Sebastiaan Bornauw', 'ZAG', 73),
(116, 'Fábio Vieira', 'MAT', 77),
(116, 'Albert Sambi Lokonga', 'MC', 75),
(116, 'Nicolai Remberg', 'VOL', 73),
(116, 'Albert Grønbaek', 'MAT', 72),
(116, 'Bilal Nadir', 'MC', 70),
(116, 'Terem Moffi', 'ATA', 74),
(116, 'Patson Daka', 'ATA', 73),
(116, 'Alexander Røssing-Lelesiit', 'PE', 68),
(116, 'Immanuel Pherai', 'MAT', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 116 AND nome = 'Zakaria El Ouahdi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 116 AND nome = 'Zakaria El Ouahdi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 116 AND nome = 'Miro Muheim';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 116 AND nome = 'Miro Muheim';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 116 AND nome = 'Jordan Torunarigha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 116 AND nome = 'Nicolás Capaldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 116 AND nome = 'Fábio Vieira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 116 AND nome = 'Fábio Vieira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 116 AND nome = 'Albert Sambi Lokonga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 116 AND nome = 'Nicolai Remberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 116 AND nome = 'Albert Grønbaek';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 116 AND nome = 'Albert Grønbaek';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 116 AND nome = 'Bilal Nadir';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 116 AND nome = 'Bilal Nadir';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 116 AND nome = 'Terem Moffi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 116 AND nome = 'Alexander Røssing-Lelesiit';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 116 AND nome = 'Immanuel Pherai';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 116 AND nome = 'Immanuel Pherai';

-- ---- Borussia Mönchengladbach (Clube, Alemanha) ---------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(117, 'Borussia Mönchengladbach', 'https://upload.wikimedia.org/wikipedia/commons/8/81/Borussia_M%C3%B6nchengladbach_logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 117;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 117;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(117, 'Moritz Nicolas', 'GOL', 76),
(117, 'Daniel Batz', 'GOL', 68),
(117, 'Joe Scally', 'LD', 75),
(117, 'Lukas Ullrich', 'LE', 72),
(117, 'Ko Itakura', 'ZAG', 77),
(117, 'Kevin Diks', 'ZAG', 76),
(117, 'Fabio Chiarodia', 'ZAG', 70),
(117, 'Philipp Sander', 'VOL', 74),
(117, 'Jens Castrop', 'MC', 75),
(117, 'Florian Neuhaus', 'MC', 75),
(117, 'Hugo Bolin', 'PE', 73),
(117, 'Enzo Leopold', 'MC', 70),
(117, 'Tim Kleindienst', 'ATA', 79),
(117, 'Nicolas Kühn', 'PD', 78),
(117, 'Franck Honorat', 'PD', 76),
(117, 'Robin Hack', 'PE', 75);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 117 AND nome = 'Joe Scally';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 117 AND nome = 'Joe Scally';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 117 AND nome = 'Lukas Ullrich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 117 AND nome = 'Ko Itakura';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 117 AND nome = 'Kevin Diks';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 117 AND nome = 'Kevin Diks';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 117 AND nome = 'Fabio Chiarodia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 117 AND nome = 'Philipp Sander';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 117 AND nome = 'Philipp Sander';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 117 AND nome = 'Jens Castrop';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 117 AND nome = 'Florian Neuhaus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 117 AND nome = 'Florian Neuhaus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 117 AND nome = 'Hugo Bolin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 117 AND nome = 'Hugo Bolin';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 117 AND nome = 'Enzo Leopold';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 117 AND nome = 'Nicolas Kühn';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 117 AND nome = 'Franck Honorat';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 117 AND nome = 'Robin Hack';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 117 AND nome = 'Robin Hack';

-- ---- Werder Bremen (Clube, Alemanha) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(118, 'Werder Bremen', 'https://upload.wikimedia.org/wikipedia/commons/b/be/SV-Werder-Bremen-Logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1D9053' WHERE id_time_real = 118;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 118;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(118, 'Karl Hein', 'GOL', 72),
(118, 'Alexander Schlager', 'GOL', 70),
(118, 'Mitchell Weiser', 'LD', 76),
(118, 'Olivier Deman', 'LE', 72),
(118, 'Marco Friedl', 'ZAG', 77),
(118, 'Amos Pieper', 'ZAG', 75),
(118, 'Oskar Wójcik', 'ZAG', 70),
(118, 'Jens Stage', 'MC', 77),
(118, 'Senne Lynen', 'VOL', 76),
(118, 'Ludovit Reis', 'MC', 72),
(118, 'Chuki', 'MAT', 72),
(118, 'Youri Regeer', 'VOL', 70),
(118, 'Niclas Füllkrug', 'ATA', 77),
(118, 'Marco Grüll', 'PE', 74),
(118, 'Justin Njinmah', 'PD', 72),
(118, 'Eren Dinkçi', 'PD', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 118 AND nome = 'Mitchell Weiser';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 118 AND nome = 'Olivier Deman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 118 AND nome = 'Marco Friedl';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 118 AND nome = 'Jens Stage';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 118 AND nome = 'Jens Stage';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 118 AND nome = 'Senne Lynen';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 118 AND nome = 'Ludovit Reis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 118 AND nome = 'Chuki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 118 AND nome = 'Chuki';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 118 AND nome = 'Youri Regeer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 118 AND nome = 'Marco Grüll';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 118 AND nome = 'Marco Grüll';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 118 AND nome = 'Justin Njinmah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 118 AND nome = 'Justin Njinmah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 118 AND nome = 'Eren Dinkçi';

-- ---- Union Berlin (Clube, Alemanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(119, 'Union Berlin', 'https://upload.wikimedia.org/wikipedia/commons/4/44/1._FC_Union_Berlin_Logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#EB1923' WHERE id_time_real = 119;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 119;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(119, 'Frederik Rönnow', 'GOL', 77),
(119, 'Matheo Raab', 'GOL', 68),
(119, 'Josip Juranovic', 'LD', 74),
(119, 'Derrick Köhn', 'LE', 73),
(119, 'Leopold Querfeld', 'ZAG', 76),
(119, 'Zeno Van Den Bosch', 'ZAG', 72),
(119, 'Felix Uduokhai', 'ZAG', 73),
(119, 'Rani Khedira', 'VOL', 76),
(119, 'András Schäfer', 'MC', 74),
(119, 'Aljoscha Kemlein', 'VOL', 72),
(119, 'Janik Haberer', 'MC', 72),
(119, 'Woo-yeong Jeong', 'MAT', 72),
(119, 'Andrej Ilic', 'ATA', 74),
(119, 'Emmanuel Latte Lath', 'ATA', 74),
(119, 'Oliver Burke', 'ATA', 72),
(119, 'Robert Skov', 'PE', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 119 AND nome = 'Josip Juranovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 119 AND nome = 'Josip Juranovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 119 AND nome = 'Derrick Köhn';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 119 AND nome = 'Felix Uduokhai';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 119 AND nome = 'Felix Uduokhai';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 119 AND nome = 'Rani Khedira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 119 AND nome = 'Rani Khedira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 119 AND nome = 'András Schäfer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 119 AND nome = 'András Schäfer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 119 AND nome = 'Aljoscha Kemlein';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 119 AND nome = 'Janik Haberer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 119 AND nome = 'Woo-yeong Jeong';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 119 AND nome = 'Woo-yeong Jeong';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 119 AND nome = 'Andrej Ilic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 119 AND nome = 'Emmanuel Latte Lath';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 119 AND nome = 'Emmanuel Latte Lath';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 119 AND nome = 'Oliver Burke';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 119 AND nome = 'Robert Skov';

-- ---- Schalke 04 (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(120, 'Schalke 04', 'https://upload.wikimedia.org/wikipedia/commons/6/6d/FC_Schalke_04_Logo.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#004D9D' WHERE id_time_real = 120;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 120;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(120, 'Loris Karius', 'GOL', 72),
(120, 'Kevin Müller', 'GOL', 68),
(120, 'Adrian Gantenbein', 'LD', 68),
(120, 'Robin Gosens', 'LE', 77),
(120, 'Maximilian Wöber', 'ZAG', 74),
(120, 'Nikola Katic', 'ZAG', 72),
(120, 'Mertcan Ayhan', 'ZAG', 68),
(120, 'Soufiane El-Faouzi', 'MC', 72),
(120, 'Ron Schallenberg', 'VOL', 71),
(120, 'Dejan Ljubicic', 'VOL', 72),
(120, 'Adil Aouchiche', 'MAT', 72),
(120, 'Kenan Karaman', 'MAT', 72),
(120, 'Edin Dzeko', 'ATA', 76),
(120, 'Moussa Sylla', 'ATA', 72),
(120, 'Hee-chan Hwang', 'ATA', 73),
(120, 'Junior Dina Ebimbe', 'PD', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 120 AND nome = 'Adrian Gantenbein';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 120 AND nome = 'Robin Gosens';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 120 AND nome = 'Maximilian Wöber';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 120 AND nome = 'Mertcan Ayhan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 120 AND nome = 'Mertcan Ayhan';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 120 AND nome = 'Soufiane El-Faouzi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 120 AND nome = 'Soufiane El-Faouzi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 120 AND nome = 'Ron Schallenberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 120 AND nome = 'Ron Schallenberg';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 120 AND nome = 'Adil Aouchiche';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 120 AND nome = 'Adil Aouchiche';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 120 AND nome = 'Kenan Karaman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 120 AND nome = 'Kenan Karaman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 120 AND nome = 'Moussa Sylla';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 120 AND nome = 'Moussa Sylla';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 120 AND nome = 'Hee-chan Hwang';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 120 AND nome = 'Hee-chan Hwang';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 120 AND nome = 'Junior Dina Ebimbe';

-- ---- Elversberg (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(121, 'Elversberg', 'https://upload.wikimedia.org/wikipedia/commons/d/d4/SV_Elversberg_Logo_2021.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#1C1C1C' WHERE id_time_real = 121;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 121;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(121, 'Nicolas Kristof', 'GOL', 68),
(121, 'Tim Boss', 'GOL', 64),
(121, 'Jan Gyamerah', 'LD', 66),
(121, 'Lasse Günther', 'LE', 68),
(121, 'Luca Sirch', 'ZAG', 67),
(121, 'Lukas Pinckert', 'ZAG', 66),
(121, 'Maximilian Rohr', 'ZAG', 66),
(121, 'Lukasz Poreba', 'VOL', 70),
(121, 'Felix Keidel', 'VOL', 67),
(121, 'Amara Condé', 'VOL', 66),
(121, 'Noah Darvich', 'MAT', 66),
(121, 'Francis Onyeka', 'MAT', 66),
(121, 'David Mokwa', 'ATA', 68),
(121, 'Noel Futkeu', 'ATA', 67),
(121, 'Lukas Petkov', 'PD', 67),
(121, 'Tom Zimmerschied', 'PE', 66);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 121 AND nome = 'Jan Gyamerah';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 121 AND nome = 'Lasse Günther';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 121 AND nome = 'Luca Sirch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 121 AND nome = 'Luca Sirch';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 121 AND nome = 'Lukas Pinckert';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 121 AND nome = 'Maximilian Rohr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 121 AND nome = 'Lukasz Poreba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 121 AND nome = 'Amara Condé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 121 AND nome = 'Noah Darvich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 121 AND nome = 'Noah Darvich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 121 AND nome = 'Francis Onyeka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 121 AND nome = 'Francis Onyeka';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 121 AND nome = 'David Mokwa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 121 AND nome = 'Lukas Petkov';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 121 AND nome = 'Lukas Petkov';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 121 AND nome = 'Tom Zimmerschied';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 121 AND nome = 'Tom Zimmerschied';

-- ---- Paderborn 07 (Clube, Alemanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(122, 'Paderborn 07', 'https://upload.wikimedia.org/wikipedia/commons/6/67/SC_Paderborn_07_Logo_new.svg', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#005CA9' WHERE id_time_real = 122;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 122;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(122, 'Markus Schubert', 'GOL', 66),
(122, 'Nahuel Noll', 'GOL', 66),
(122, 'Ruben Müller', 'PD', 63),
(122, 'Raphael Obermair', 'PE', 66),
(122, 'Felix Götze', 'ZAG', 66),
(122, 'Tjark Scheller', 'ZAG', 65),
(122, 'Marcel Hoffmeier', 'ZAG', 66),
(122, 'Santiago Castañeda', 'VOL', 67),
(122, 'Laurin Ulrich', 'MC', 65),
(122, 'Sebastian Klaas', 'MC', 65),
(122, 'Luka Duric', 'MC', 63),
(122, 'Marvin Pieringer', 'ATA', 67),
(122, 'Rayan Philippe', 'PD', 66),
(122, 'Laurin Curda', 'PD', 65),
(122, 'Gabriel Vidovic', 'PE', 65),
(122, 'Steffen Tigges', 'ATA', 65);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 122 AND nome = 'Raphael Obermair';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 122 AND nome = 'Felix Götze';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 122 AND nome = 'Tjark Scheller';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 122 AND nome = 'Santiago Castañeda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 122 AND nome = 'Laurin Ulrich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 122 AND nome = 'Sebastian Klaas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 122 AND nome = 'Luka Duric';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 122 AND nome = 'Marvin Pieringer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 122 AND nome = 'Marvin Pieringer';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 122 AND nome = 'Rayan Philippe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 122 AND nome = 'Rayan Philippe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 122 AND nome = 'Gabriel Vidovic';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 122 AND nome = 'Gabriel Vidovic';

-- ---------------------------------------------------------------------
-- POSICOES SECUNDARIAS
-- Cada jogador pode ter de 0 a 3 posicoes secundarias, onde rende o over
-- TOTAL (sem desconto de fora de posicao). Quem nao aparece aqui nao tem
-- nenhuma. Os ids seguem a ordem de insercao dos jogadores acima:
-- 1-16 Corinthians, 17-32 Milan, 33-48 São Paulo, 49-64 Barcelona,
-- 65-80 Base Global, 81-96 Santos, 97-112 Brasil, 113-128 França,
-- 129-144 Portugal, 145-160 Brasil 2002, 161-176 Holanda, 177-192
-- Arsenal, 193-208 Flamengo, 209-224 Real Madrid, 225-240 PSG, 241-256
-- Bayern de Munique, 257-272 Manchester City, 273-288 Inter de Milão.
-- ---------------------------------------------------------------------
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) VALUES
-- Corinthians
(2, 'LE'), (2, 'PD'),                      -- Matheuzinho (LD)
(3, 'VOL'),                                -- Gabriel Paulista (ZAG)
(4, 'VOL'),                                -- Gustavo Henrique (ZAG)
(5, 'LD'), (5, 'PE'),                      -- Matheus Bidu (LE)
(6, 'ZAG'), (6, 'MC'),                     -- Raniele (VOL)
(7, 'ZAG'), (7, 'MC'),                     -- Allan (VOL)
(8, 'MC'), (8, 'PD'), (8, 'PE'),           -- Rodrigo Garro (MAT)
(9, 'VOL'), (9, 'MAT'),                    -- Breno Bidon (MC)
(10, 'PE'), (10, 'PD'),                    -- Jesse Lingard (MAT)
(11, 'MAT'), (11, 'PD'), (11, 'PE'),       -- André Carrillo (MC)
(13, 'MAT'), (13, 'PD'), (13, 'PE'),       -- Memphis Depay (ATA)
(14, 'PD'), (14, 'PE'),                    -- Yuri Alberto (ATA)
(15, 'MAT'),                               -- Pedro Raul (ATA)
-- Milan
(18, 'MC'), (18, 'PD'),                    -- A. Saelemaekers (LD) versatil, joga de ponta e de meia
(21, 'LD'),                                -- Pervis Estupiñán (LE) tambem joga de lateral direito
(23, 'MC'),                                -- Ismaël Bennacer (VOL) tambem joga de meia
(24, 'VOL'), (24, 'MAT'),                  -- Adrien Rabiot (MC)
(25, 'VOL'), (25, 'MAT'),                  -- R. Loftus-Cheek (MC)
(26, 'MAT'), (26, 'PE'), (26, 'ATA'),      -- Christian Pulisic (PD) o mais versatil do elenco
(28, 'PD'), (28, 'ATA'),                   -- Rafael Leão (PE) tambem joga do outro lado e centralizado
(29, 'MAT'), (29, 'PE'),                   -- C. Nkunku (ATA)
(30, 'MAT'),                               -- Gonçalo Ramos (ATA)
-- São Paulo
(34, 'LE'), (34, 'PD'),                    -- Wendell (LD)
(36, 'VOL'),                               -- Rafael Toloi (ZAG)
(37, 'LD'), (37, 'PE'),                    -- Enzo Díaz (LE)
(38, 'MC'),                                -- Pablo Maia (VOL)
(39, 'VOL'), (39, 'MAT'),                  -- Marcos Antônio (MC)
(40, 'VOL'), (40, 'MAT'),                  -- Damián Bobadilla (MC)
(41, 'PE'), (41, 'MAT'),                   -- Lucas Moura (PD)
(42, 'MAT'),                               -- Calleri (ATA)
(43, 'MC'), (43, 'MAT'), (43, 'PD'),       -- Ferreirinha (PE)
(45, 'LE'), (45, 'ZAG'),                   -- Cédric Soares (LD)
(46, 'LD'), (46, 'VOL'),                   -- Robert Arboleda (ZAG)
(47, 'MAT'), (47, 'PE'),                   -- Artur (PD)
(48, 'MAT'), (48, 'PD'),                   -- Luciano (ATA)
-- Barcelona
(50, 'ZAG'),                               -- Jules Koundé (LD) formado como zagueiro
(52, 'VOL'),                               -- Eric García (ZAG)
(53, 'PE'),                                -- Alejandro Balde (LE)
(54, 'VOL'),                               -- Frenkie de Jong (MC) tambem joga de meia
(55, 'MAT'),                               -- Pedri (MC)
(56, 'MC'), (56, 'PE'),                    -- Dani Olmo (MAT)
(57, 'MAT'), (57, 'PE'), (57, 'ATA'),      -- Lamine Yamal (PD) tambem joga do outro lado e centralizado
(58, 'ZAG'), (58, 'MC'),                   -- Rodri (VOL)
(59, 'MAT'), (59, 'PE'), (59, 'ATA'),      -- Raphinha (PD) tambem joga do outro lado e centralizado
(61, 'VOL'),                               -- Andreas Christensen (ZAG)
(62, 'LE'), (62, 'MC'),                    -- João Cancelo (LD)
(63, 'MAT'), (63, 'PD'), (63, 'ATA'),      -- Fermín López (MC) tambem joga aberto e centralizado
(64, 'PD'), (64, 'ATA'),                   -- Anthony Gordon (PE)
-- Base Global
(72, 'ZAG'), (72, 'MC'),                   -- Tarcísio Bueno (VOL) tambem cobre a zaga e o meio
(74, 'PD'), (74, 'PE'),                    -- Higino Salvatti (MC) tambem joga aberto pelos lados
-- Santos
(83, 'LE'), (83, 'PD'),                    -- Rodinei (LD)
(84, 'LE'),                                -- Luan Peres (ZAG)
(85, 'VOL'),                               -- Lucas Veríssimo (ZAG)
(86, 'VOL'),                               -- Willian Arão (ZAG)
(87, 'LD'), (87, 'ZAG'),                   -- Escobar (LE)
(88, 'ZAG'), (88, 'MC'),                   -- Gabriel Menino (VOL)
(89, 'VOL'), (89, 'MAT'),                  -- Arthur (MC)
(90, 'VOL'),                               -- João Schmidt (MC)
(91, 'MC'), (91, 'PD'), (91, 'PE'),        -- Gabriel Bontempo (MAT)
(92, 'MC'), (92, 'MAT'), (92, 'PE'),       -- Rollheiser (PD)
(93, 'PD'), (93, 'PE'), (93, 'ATA'),       -- Neymar (MAT)
(94, 'PE'), (94, 'PD'),                    -- Philippe Coutinho (MAT)
(95, 'PD'), (95, 'PE'),                    -- Everton Cebolinha (ATA)
(96, 'MAT'),                               -- Gabigol (ATA)
-- Brasil
(99, 'LE'), (99, 'ZAG'), (99, 'VOL'),      -- Danilo (LD)
(100, 'ZAG'), (100, 'MC'),                 -- Alex Sandro (LE)
(101, 'LD'), (101, 'VOL'),                 -- Marquinhos (ZAG)
(102, 'LE'),                               -- Gabriel Magalhães (ZAG)
(104, 'ZAG'), (104, 'MC'),                 -- Casemiro (VOL)
(105, 'MC'),                               -- Éderson (VOL)
(106, 'VOL'), (106, 'MAT'),                -- Bruno Guimarães (MC)
(107, 'MC'), (107, 'PE'), (107, 'ATA'),    -- Lucas Paquetá (MAT)
(108, 'PD'), (108, 'ATA'),                 -- Vinícius Júnior (PE)
(109, 'PD'), (109, 'PE'), (109, 'ATA'),    -- Neymar (MAT)
(110, 'PD'), (110, 'ATA'),                 -- Gabriel Martinelli (PE)
(111, 'MAT'), (111, 'PE'), (111, 'ATA'),   -- Raphinha (PD)
(112, 'PD'), (112, 'PE'),                  -- Endrick (ATA)
-- França
(115, 'ZAG'),                              -- Jules Koundé (LD)
(116, 'PE'),                               -- Theo Hernández (LE)
(119, 'LD'),                               -- Dayot Upamecano (ZAG)
(120, 'ZAG'), (120, 'MC'),                 -- Aurélien Tchouaméni (VOL)
(121, 'MC'),                               -- N'Golo Kanté (VOL)
(122, 'VOL'), (122, 'MAT'),                -- Adrien Rabiot (MC)
(123, 'LD'), (123, 'VOL'),                 -- Warren Zaïre-Emery (MC)
(124, 'VOL'),                              -- Manu Koné (MC)
(125, 'MC'), (125, 'PD'), (125, 'PE'),     -- Michael Olise (MAT)
(126, 'MAT'), (126, 'PE'), (126, 'ATA'),   -- Ousmane Dembélé (PD)
(127, 'PD'), (127, 'ATA'),                 -- Bradley Barcola (PE)
(128, 'PD'), (128, 'PE'),                  -- Kylian Mbappé (ATA)
-- Portugal
(132, 'LE'),                               -- Gonçalo Inácio (ZAG)
(133, 'PE'),                               -- Nuno Mendes (LE)
(134, 'LE'),                               -- Diogo Dalot (LD)
(135, 'LE'), (135, 'MC'),                  -- João Cancelo (LD)
(136, 'MC'), (136, 'PD'),                  -- Bruno Fernandes (MAT)
(137, 'VOL'), (137, 'MAT'), (137, 'PD'),   -- Bernardo Silva (MC)
(138, 'VOL'), (138, 'MAT'),                -- Vitinha (MC)
(139, 'MC'),                               -- João Neves (VOL)
(140, 'ZAG'), (140, 'MC'),                 -- Rúben Neves (VOL)
(141, 'PE'),                               -- Cristiano Ronaldo (ATA)
(142, 'PD'), (142, 'ATA'),                 -- Rafael Leão (PE)
(143, 'MAT'),                              -- Gonçalo Ramos (ATA)
(144, 'MAT'), (144, 'PE'),                 -- Francisco Conceição (PD)
-- Brasil 2002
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
(159, 'PE'), (159, 'ATA'),                 -- Rivaldo (MAT)
(160, 'MAT'), (160, 'PD'),                 -- Denílson (PE)
-- Holanda
(164, 'PD'),                               -- Denzel Dumfries (LD)
(165, 'LE'),                               -- Micky van de Ven (ZAG)
(166, 'LD'), (166, 'LE'),                  -- Jurriën Timber (ZAG)
(167, 'LE'),                               -- Nathan Aké (ZAG)
(168, 'VOL'),                              -- Frenkie de Jong (MC)
(169, 'VOL'),                              -- Ryan Gravenberch (MC)
(170, 'VOL'), (170, 'MAT'),                -- Tijjani Reijnders (MC)
(171, 'VOL'), (171, 'MAT'),                -- Teun Koopmeiners (MC)
(172, 'MAT'), (172, 'ATA'),                -- Cody Gakpo (PE)
(173, 'MAT'), (173, 'PD'), (173, 'PE'),    -- Memphis Depay (ATA)
(174, 'ATA'),                              -- Donyell Malen (PD)
(175, 'PD'),                               -- Crysencio Summerville (PE)
-- Arsenal
(180, 'ZAG'),                              -- Ben White (LD)
(181, 'LE'),                               -- Gabriel Magalhães (ZAG)
(182, 'LD'), (182, 'LE'),                  -- Jurriën Timber (ZAG)
(183, 'ZAG'),                              -- Riccardo Calafiori (LE)
(184, 'MC'), (184, 'PD'),                  -- Martin Ødegaard (MAT)
(185, 'MC'), (185, 'PE'),                  -- Eberechi Eze (MAT)
(186, 'VOL'), (186, 'MAT'),                -- Mikel Merino (MC)
(187, 'MC'),                               -- Martín Zubimendi (VOL)
(188, 'VOL'), (188, 'MAT'),                -- Bruno Guimarães (MC)
(189, 'MC'),                               -- Declan Rice (VOL)
(190, 'MAT'), (190, 'PE'),                 -- Bukayo Saka (PD)
(192, 'MC'), (192, 'MAT'),                 -- Kai Havertz (ATA)
-- Flamengo
(196, 'VOL'),                              -- Léo Pereira (ZAG)
(197, 'LE'), (197, 'ZAG'), (197, 'VOL'),   -- Danilo (LD)
(198, 'ZAG'), (198, 'MC'),                 -- Alex Sandro (LE)
(199, 'ZAG'),                              -- Emerson Royal (LD)
(200, 'MC'), (200, 'PE'),                  -- Giorgian de Arrascaeta (MAT)
(201, 'MC'), (201, 'PE'), (201, 'ATA'),    -- Lucas Paquetá (MAT)
(202, 'MAT'),                              -- Nicolás de la Cruz (MC)
(203, 'MC'),                               -- Jorginho (VOL)
(204, 'ZAG'), (204, 'MC'),                 -- Erick Pulgar (VOL)
(206, 'PD'), (206, 'ATA'),                 -- Samuel Lino (PE)
(207, 'PE'), (207, 'ATA'),                 -- Luiz Araújo (PD)
(208, 'PE'), (208, 'ATA'),                 -- Gonzalo Plata (PD)
-- Real Madrid
(211, 'ZAG'),                              -- Marc Cucurella (LE)
(212, 'LD'),                               -- Éder Militão (ZAG)
(214, 'MC'),                               -- Trent Alexander-Arnold (LD)
(216, 'MC'), (216, 'ATA'),                 -- Jude Bellingham (MAT)
(217, 'VOL'), (217, 'PD'),                 -- Federico Valverde (MC)
(218, 'VOL'), (218, 'MAT'), (218, 'PD'),   -- Bernardo Silva (MC)
(219, 'ZAG'), (219, 'MC'),                 -- Aurélien Tchouaméni (VOL)
(220, 'MC'), (220, 'PD'),                  -- Arda Güler (MAT)
(221, 'PD'), (221, 'PE'),                  -- Kylian Mbappé (ATA)
(222, 'PD'), (222, 'ATA'),                 -- Vinícius Júnior (PE)
(223, 'MAT'), (223, 'PE'), (223, 'ATA'),   -- Rodrygo (PD)
(224, 'PD'), (224, 'PE'),                  -- Endrick (ATA)
-- PSG
(227, 'PD'),                               -- Achraf Hakimi (LD)
(228, 'LE'), (228, 'VOL'),                 -- Lucas Beraldo (ZAG)
(229, 'LD'), (229, 'VOL'),                 -- Marquinhos (ZAG)
(230, 'LE'),                               -- Lucas Hernández (ZAG)
(231, 'PE'),                               -- Nuno Mendes (LE)
(232, 'LE'),                               -- Willian Pacho (ZAG)
(233, 'VOL'), (233, 'MAT'),                -- Fabián Ruiz (MC)
(234, 'VOL'), (234, 'MAT'),                -- Vitinha (MC)
(235, 'LD'), (235, 'VOL'),                 -- Warren Zaïre-Emery (MC)
(236, 'MC'),                               -- João Neves (VOL)
(237, 'MAT'), (237, 'ATA'),                -- Khvicha Kvaratskhelia (PE)
(238, 'MAT'), (238, 'PE'), (238, 'ATA'),   -- Ousmane Dembélé (PD)
(239, 'MAT'), (239, 'PE'),                 -- Désiré Doué (PD)
-- Bayern de Munique
(243, 'LD'),                               -- Dayot Upamecano (ZAG)
(245, 'VOL'), (245, 'MC'),                 -- Konrad Laimer (LD)
(247, 'PE'),                               -- Alphonso Davies (LE)
(248, 'PE'),                               -- Nathaniel Brown (LE)
(249, 'LD'), (249, 'MC'),                  -- Joshua Kimmich (VOL)
(250, 'MC'), (250, 'PE'),                  -- Jamal Musiala (MAT)
(251, 'MC'),                               -- Aleksandar Pavlović (VOL)
(252, 'MC'), (252, 'PD'),                  -- Ismael Saibari (MAT)
(253, 'MAT'),                              -- Harry Kane (ATA)
(254, 'MC'), (254, 'PD'), (254, 'PE'),     -- Michael Olise (MAT)
(255, 'PD'), (255, 'ATA'),                 -- Luis Díaz (PE)
(256, 'PE'), (256, 'ATA'),                 -- Serge Gnabry (PD)
-- Manchester City
(261, 'LE'),                               -- Joško Gvardiol (ZAG)
(262, 'ZAG'), (262, 'MC'),                 -- Nico O'Reilly (LE)
(263, 'LD'),                               -- Abdukodir Khusanov (ZAG)
(264, 'VOL'),                              -- Enzo Fernández (MC)
(265, 'MC'), (265, 'PD'),                  -- Rayan Cherki (MAT)
(266, 'MC'), (266, 'PE'),                  -- Phil Foden (MAT)
(267, 'VOL'),                              -- Elliot Anderson (MC)
(268, 'LD'), (268, 'VOL'),                 -- Matheus Nunes (MC)
(270, 'PE'), (270, 'ATA'),                 -- Antoine Semenyo (PD)
(271, 'PD'),                               -- Jérémy Doku (PE)
(272, 'PE'), (272, 'ATA'),                 -- Iliman Ndiaye (PD)
-- Inter de Milão
(275, 'LE'),                               -- Alessandro Bastoni (ZAG)
(276, 'PE'),                               -- Federico Dimarco (LE)
(277, 'LD'),                               -- Manuel Akanji (ZAG)
(278, 'VOL'),                              -- John Stones (ZAG)
(279, 'ZAG'),                              -- Benjamin Pavard (LD)
(280, 'MAT'),                              -- Nicolò Barella (MC)
(281, 'MC'),                               -- Hakan Çalhanoğlu (VOL)
(282, 'MAT'),                              -- Piotr Zieliński (MC)
(283, 'MAT'),                              -- Henrikh Mkhitaryan (MC)
(284, 'MAT'),                              -- Curtis Jones (MC)
(286, 'PE'),                               -- Marcus Thuram (ATA)
(287, 'PD');                               -- Ange-Yoan Bonny (ATA)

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
-- NIVEL DE FORCA DOS TIMES = media da forca dos seus jogadores
-- (calculado automaticamente, conforme pedido)
-- ---------------------------------------------------------------------
UPDATE times_reais t
SET t.nivel_forca = (
    SELECT ROUND(AVG(j.forca_geral))
    FROM jogadores j
    WHERE j.id_time_real = t.id_time_real
);

-- =====================================================================
-- LOJA: pacotes (Figura 23 do TCC)
-- =====================================================================
-- Cada pacote sorteia jogadores de CLUBES das ligas (selecao e o elenco
-- inicial nao saem em pacote). Os pacotes de liga trazem o elenco inteiro;
-- Libertadores e Champions, over 75 ou mais; Copa do Mundo, 80 ou mais.
-- A chance de cada jogador sair depende da faixa do over dele
-- (ate 74, 75-79, 80-84, 85-89, 90+) e fica em php/includes/config.php
-- (BILHETES_PACOTE); a tela da loja mostra a chance de cada faixa.
INSERT INTO pacotes_loja (id_pacote, nome_pacote, custo_moedas, raridade_contida, quantidade_jogadores) VALUES
(1, 'Brasileirão',      20, 'Todos', 3),
(2, 'Libertadores',     30, 'Over 75+', 3),
(3, 'Premier League',   40, 'Todos', 3),
(4, 'Champions League', 50, 'Over 75+', 3),
(5, 'Copa do Mundo',    70, 'Over 80+', 3),
(6, 'LaLiga',           40, 'Todos', 3),
(7, 'Serie A',          40, 'Todos', 3),
(8, 'Bundesliga',       40, 'Todos', 3),
(9, 'Ligue 1',          40, 'Todos', 3);

-- Vincula quais cartas podem sair de cada pacote.
-- Usamos INSERT ... SELECT para nao precisar digitar centenas de linhas, e
-- por liga: time novo de uma liga ja entra nos pacotes dela.

-- Pacotes de liga (Brasileirão, Premier League, LaLiga, Serie A, Bundesliga,
-- Ligue 1): o pacote tem o mesmo nome da liga e traz todos os jogadores
-- dos clubes dela, de qualquer over.
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT p.id_pacote, j.id_jogador
FROM pacotes_loja p
JOIN ligas l       ON l.nome_liga = p.nome_pacote
JOIN times_reais t ON t.id_liga = l.id_liga AND t.tipo = 'Clube'
JOIN jogadores j   ON j.id_time_real = t.id_time_real;

-- Libertadores: clubes sul-americanos (hoje, os do Brasileirão)
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 2, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real AND t.tipo = 'Clube'
JOIN ligas l       ON l.id_liga = t.id_liga
WHERE l.nome_liga = 'Brasileirão' AND j.forca_geral >= 75;

-- Champions League: clubes das ligas europeias
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 4, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real AND t.tipo = 'Clube'
JOIN ligas l       ON l.id_liga = t.id_liga
WHERE l.nome_liga IN ('Premier League', 'LaLiga', 'Serie A', 'Bundesliga', 'Ligue 1')
  AND j.forca_geral >= 75;

-- Copa do Mundo: clubes de todas as ligas, so over 80 ou mais
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 5, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real AND t.tipo = 'Clube'
JOIN ligas l       ON l.id_liga = t.id_liga
WHERE j.forca_geral >= 80;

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
