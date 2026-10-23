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
(1, 'Matheus Pereira',        'MAT', 73),
(1, 'André Carrillo',         'MC',  75),
(1, 'Vitinho',                'PE',  69),
(1, 'Memphis Depay',          'ATA', 80),
(1, 'Yuri Alberto',           'ATA', 80),
(1, 'Pedro Raul',             'ATA', 73),
(1, 'Matheus Donelli',        'GOL', 69);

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
(3, 'Alan Franco',            'ZAG', 76),
(3, 'Rafael Toloi',           'ZAG', 73),
(3, 'Enzo Díaz',              'LE',  75),
(3, 'Danielzinho',            'VOL', 73),
(3, 'Marcos Antônio',         'MC',  77),
(3, 'Damián Bobadilla',       'MC',  75),
(3, 'Gonzalo Tapia',          'PD',  73),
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
(6, 'Diógenes',               'GOL', 71),
(6, 'Rodinei',                'LD',  76),
(6, 'Luan Peres',             'ZAG', 76),
(6, 'Lucas Veríssimo',        'ZAG', 78),
(6, 'Gustavo Henrique',       'ZAG', 74),
(6, 'Escobar',                'LE',  72),
(6, 'Gabriel Menino',         'VOL', 75),
(6, 'Arthur',                 'MC',  76),
(6, 'João Schmidt',           'MC',  74),
(6, 'Gabriel Bontempo',       'MAT', 72),
(6, 'Rollheiser',             'PD',  75),
(6, 'Neymar',                 'MAT', 82),
(6, 'Thaciano',               'ATA', 74),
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
(7, 'Alisson',                'GOL', 89),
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
(9, 'Diogo Dalot',            'LD',  82),
(9, 'João Cancelo',           'LD',  83),
(9, 'Bruno Fernandes',        'MAT', 87),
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
(11, 'Bart Verbruggen',        'GOL', 82),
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
(11, 'Donyell Malen',          'PD',  83),
(11, 'Crysencio Summerville',  'PE',  80),
(11, 'Brian Brobbey',          'ATA', 78);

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
(13, 'Saúl Ñíguez',            'MC',  78),
(13, 'Erick Pulgar',           'VOL', 78),
(13, 'Pedro',                  'ATA', 81),
(13, 'Samuel Lino',            'PE',  80),
(13, 'Luiz Araújo',            'PD',  77),
(13, 'Bruno Henrique',         'PE',  76);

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
(10, 'MC'), (10, 'PD'), (10, 'PE'),        -- Matheus Pereira (MAT)
(11, 'MAT'), (11, 'PD'), (11, 'PE'),       -- André Carrillo (MC)
(12, 'MAT'), (12, 'PD'),                   -- Vitinho (PE)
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
(35, 'VOL'),                               -- Alan Franco (ZAG)
(36, 'VOL'),                               -- Rafael Toloi (ZAG)
(37, 'LD'), (37, 'PE'),                    -- Enzo Díaz (LE)
(38, 'ZAG'), (38, 'MC'),                   -- Danielzinho (VOL)
(39, 'VOL'), (39, 'MAT'),                  -- Marcos Antônio (MC)
(40, 'VOL'), (40, 'MAT'),                  -- Damián Bobadilla (MC)
(41, 'MAT'), (41, 'PE'),                   -- Gonzalo Tapia (PD)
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
(86, 'VOL'),                               -- Gustavo Henrique (ZAG)
(87, 'LD'), (87, 'ZAG'),                   -- Escobar (LE)
(88, 'ZAG'), (88, 'MC'),                   -- Gabriel Menino (VOL)
(89, 'VOL'), (89, 'MAT'),                  -- Arthur (MC)
(90, 'VOL'),                               -- João Schmidt (MC)
(91, 'MC'), (91, 'PD'), (91, 'PE'),        -- Gabriel Bontempo (MAT)
(92, 'MC'), (92, 'MAT'), (92, 'PE'),       -- Rollheiser (PD)
(93, 'PD'), (93, 'PE'), (93, 'ATA'),       -- Neymar (MAT)
(94, 'MAT'), (94, 'PD'),                   -- Thaciano (ATA)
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
(203, 'VOL'),                              -- Saúl Ñíguez (MC)
(204, 'ZAG'), (204, 'MC'),                 -- Erick Pulgar (VOL)
(206, 'PD'), (206, 'ATA'),                 -- Samuel Lino (PE)
(207, 'PE'), (207, 'ATA'),                 -- Luiz Araújo (PD)
(208, 'ATA'),                              -- Bruno Henrique (PE)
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
-- inicial nao saem em pacote), com over 75 ou mais (80 ou mais na Copa do
-- Mundo). A chance de cada jogador sair depende da faixa do over dele
-- (75-79, 80-84, 85-89, 90+) e fica em php/includes/config.php
-- (BILHETES_PACOTE); a tela da loja mostra a chance de cada faixa.
INSERT INTO pacotes_loja (id_pacote, nome_pacote, custo_moedas, raridade_contida, quantidade_jogadores) VALUES
(1, 'Brasileirão',      20, 'Over 75+', 3),
(2, 'Libertadores',     30, 'Over 75+', 3),
(3, 'Premier League',   40, 'Over 75+', 3),
(4, 'Champions League', 50, 'Over 75+', 3),
(5, 'Copa do Mundo',    70, 'Over 80+', 3),
(6, 'LaLiga',           40, 'Over 75+', 3),
(7, 'Serie A',          40, 'Over 75+', 3),
(8, 'Bundesliga',       40, 'Over 75+', 3),
(9, 'Ligue 1',          40, 'Over 75+', 3);

-- Vincula quais cartas podem sair de cada pacote.
-- Usamos INSERT ... SELECT para nao precisar digitar centenas de linhas, e
-- por liga: time novo de uma liga ja entra nos pacotes dela.

-- Pacotes de liga (Brasileirão, Premier League, LaLiga, Serie A, Bundesliga,
-- Ligue 1): o pacote tem o mesmo nome da liga e traz os clubes dela.
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT p.id_pacote, j.id_jogador
FROM pacotes_loja p
JOIN ligas l       ON l.nome_liga = p.nome_pacote
JOIN times_reais t ON t.id_liga = l.id_liga AND t.tipo = 'Clube'
JOIN jogadores j   ON j.id_time_real = t.id_time_real
WHERE j.forca_geral >= 75;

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
