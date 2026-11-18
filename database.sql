-- =====================================================================
-- GLOBAL LEAGUE SIMULATOR - Banco de dados (MySQL / MariaDB)
-- Trabalho de Graduacao - Analise e Desenvolvimento de Sistemas
-- =====================================================================
-- COMO USAR:
--   1) Abra o phpMyAdmin (XAMPP) -> aba "Importar" -> escolha este arquivo
--   2) Ou, pelo terminal:  mysql -u root -p < database.sql
-- Este arquivo APAGA e RECRIA o banco. Nao rode em producao com dados reais.
-- =====================================================================

-- O arquivo esta em UTF-8: sem esta linha, a importacao pelo terminal grava
-- os acentos errados ("SÃ£o Paulo" em vez de "São Paulo").
SET NAMES utf8mb4;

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
(7, 'Bundesliga',     'liga_bundesliga.webp',  6),
(8, 'Times Especiais', 'liga_especiais.webp',  8),   -- times historicos (ex.: Brasil 2002)
(9, 'Outros clubes',   'liga_outros.webp',     9);   -- clubes de paises sem liga propria no jogo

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
    -- 'Clube' ou 'Selecao'. As selecoes so saem no pacote Copa do Mundo (e as
    -- historicas, dos Times Especiais, no Prime) -- ver os pacotes mais abaixo.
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
    -- Liga do time no filtro da escolha de times (NULL = nao aparece no filtro,
    -- caso do Base Global, que fica fora do Modo Mundo).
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
-- A chave unica (usuario + jogador) garante uma linha por jogador: carta
-- repetida soma em quantidade_copias, em vez de criar outra linha.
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
--     3 LaLiga, 4 Serie A, 5 Seleções, 6 Ligue 1, 7 Bundesliga,
--     8 Times Especiais, 9 Outros clubes.
--   * esquema_padrao: o esquema que melhor encaixa no elenco (ver
--     melhorEsquemaDoElenco(), em php/includes/funcoes.php).
--   * cor_principal: cor da camisa titular (pinta os jogadores no campo).
--   * Selecao (tipo = 'Selecao') so sai no pacote Copa do Mundo (as historicas,
--     dos Times Especiais, no Prime).
--   * Jogador que esta em mais de um time (ex.: clube e selecao) tem o
--     mesmo over em todos eles. A posicao pode mudar, conforme a funcao dele
--     em cada time (ex.: Declan Rice e VOL no Arsenal e MC na Inglaterra).
--   * raridade e nivel_forca sao calculados mais abaixo, a partir do over.

-- ---- Corinthians (Clube, Brasil) ------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 1,
    nome_time        = 'Corinthians',
    escudo           = 'escudos/corinthians.webp',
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
    escudo           = 'escudos/milan.webp',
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
    escudo           = 'escudos/sao_paulo.webp',
    pais_origem      = 'Brasil',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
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
    escudo           = 'escudos/barcelona.webp',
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
-- loja: o time nao tem liga e nao esta nas listas da Libertadores e da Champions.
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
    escudo           = 'escudos/santos.webp',
    pais_origem      = 'Brasil',
    tipo             = 'Clube',
    esquema_padrao   = '4-3-3',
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
    escudo           = 'escudos/brasil.webp',
    pais_origem      = 'Brasil',
    tipo             = 'Selecao',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#FFDC02',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(7, 'Alisson',               'GOL', 87),
(7, 'Ederson',               'GOL', 88),
(7, 'Douglas Santos',        'LE',  78),
(7, 'Alex Sandro',           'LE',  77),
(7, 'Marquinhos',            'ZAG', 87),
(7, 'Gabriel Magalhães',    'ZAG', 86),
(7, 'Bremer',                'ZAG', 84),
(7, 'Bruno Guimarães',      'MC',  85),
(7, 'Casemiro',              'VOL', 83),
(7, 'Éderson',              'MC',  82),
(7, 'Lucas Paquetá',        'MAT', 81),
(7, 'Neymar',                'MAT', 82),
(7, 'Vinícius Júnior',     'PE',  91),
(7, 'Raphinha',              'ATA', 88),
(7, 'Matheus Cunha',         'ATA', 83),
(7, 'Gabriel Martinelli',    'PE',  84);

-- ---- França (Seleção, França) ---------------------------------------
-- Elenco da Copa do Mundo 2026.
INSERT INTO times_reais SET
    id_time_real     = 8,
    nome_time        = 'França',
    escudo           = 'escudos/franca.webp',
    pais_origem      = 'França',
    tipo             = 'Selecao',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#0055A4',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(8, 'Mike Maignan',          'GOL', 87),
(8, 'Brice Samba',           'GOL', 79),
(8, 'Jules Koundé',         'LD',  85),
(8, 'Theo Hernández',       'LE',  85),
(8, 'William Saliba',        'ZAG', 87),
(8, 'Dayot Upamecano',       'ZAG', 87),
(8, 'Ibrahima Konaté',      'ZAG', 85),
(8, 'Aurélien Tchouaméni', 'VOL', 86),
(8, 'Warren Zaïre-Emery',   'MC',  83),
(8, 'Adrien Rabiot',         'MC',  84),
(8, 'Rayan Cherki',          'MAT', 86),
(8, 'Manu Koné',            'MC',  80),
(8, 'Kylian Mbappé',        'ATA', 94),
(8, 'Ousmane Dembélé',     'ATA', 90),
(8, 'Michael Olise',         'PD',  90),
(8, 'Désiré Doué',        'PD',  86);

-- ---- Portugal (Seleção, Portugal) -----------------------------------
-- Elenco da Copa do Mundo 2026.
INSERT INTO times_reais SET
    id_time_real     = 9,
    nome_time        = 'Portugal',
    escudo           = 'escudos/portugal.webp',
    pais_origem      = 'Portugal',
    tipo             = 'Selecao',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#C8102E',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(9, 'Diogo Costa',           'GOL', 85),
(9, 'Rui Silva',             'GOL', 79),
(9, 'João Cancelo',         'LD',  83),
(9, 'Nuno Mendes',           'LE',  89),
(9, 'Rúben Dias',           'ZAG', 88),
(9, 'Gonçalo Inácio',      'ZAG', 82),
(9, 'Renato Veiga',          'ZAG', 80),
(9, 'Vitinha',               'VOL', 90),
(9, 'João Neves',           'MC',  88),
(9, 'Bruno Fernandes',       'MAT', 86),
(9, 'Bernardo Silva',        'MAT', 87),
(9, 'Rúben Neves',          'VOL', 82),
(9, 'Cristiano Ronaldo',     'ATA', 86),
(9, 'Rafael Leão',          'PE',  83),
(9, 'Pedro Neto',            'PD',  81),
(9, 'Francisco Conceição', 'PD',  80);

-- ---- Brasil 2002 (Seleção, Brasil) ----------------------------------
-- Elenco pentacampeao do mundo (Copa de 2002).
INSERT INTO times_reais SET
    id_time_real     = 10,
    nome_time        = 'Brasil 2002',
    escudo           = 'escudos/brasil.webp',
    pais_origem      = 'Brasil',
    tipo             = 'Selecao',
    esquema_padrao   = '4-2-3-1',
    cor_principal    = '#C9962F',
    id_liga          = 8,         -- Times Especiais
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
    escudo           = 'escudos/holanda.webp',
    pais_origem      = 'Holanda',
    tipo             = 'Selecao',
    esquema_padrao   = '4-3-3',
    cor_principal    = '#F36C21',
    id_liga          = 5,         -- Seleções
    disponivel_mundo = 1;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(11, 'Bart Verbruggen',       'GOL', 80),
(11, 'Mark Flekken',          'GOL', 77),
(11, 'Denzel Dumfries',       'LD',  83),
(11, 'Jorrel Hato',           'LE',  77),
(11, 'Virgil van Dijk',       'ZAG', 88),
(11, 'Micky van de Ven',      'ZAG', 82),
(11, 'Jan Paul van Hecke',    'ZAG', 81),
(11, 'Ryan Gravenberch',      'VOL', 85),
(11, 'Frenkie de Jong',       'MC',  86),
(11, 'Tijjani Reijnders',     'MC',  84),
(11, 'Teun Koopmeiners',      'VOL', 79),
(11, 'Justin Kluivert',       'MAT', 79),
(11, 'Cody Gakpo',            'PE',  82),
(11, 'Donyell Malen',         'ATA', 82),
(11, 'Memphis Depay',         'ATA', 80),
(11, 'Noa Lang',              'PE',  80);

-- ---- Arsenal (Clube, Inglaterra) ------------------------------------
INSERT INTO times_reais SET
    id_time_real     = 12,
    nome_time        = 'Arsenal',
    escudo           = 'escudos/arsenal.webp',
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
    escudo           = 'escudos/flamengo.webp',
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
    escudo           = 'escudos/real_madrid.webp',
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
    escudo           = 'escudos/psg.webp',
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
    escudo           = 'escudos/bayern_de_munique.webp',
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
    escudo           = 'escudos/manchester_city.webp',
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
    escudo           = 'escudos/inter_de_milao.webp',
    pais_origem      = 'Itália',
    tipo             = 'Clube',
    esquema_padrao   = '5-3-2',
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
(19, 'Red Bull Bragantino', 'escudos/red_bull_bragantino.webp', 'Brasil', 'Clube');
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

-- ---- Palmeiras (Clube, Brasil) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(20, 'Palmeiras', 'escudos/palmeiras.webp', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#006437' WHERE id_time_real = 20;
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

-- ---- Athletico-PR (Clube, Brasil) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(21, 'Athletico-PR', 'escudos/athletico_pr.webp', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C8102E' WHERE id_time_real = 21;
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

-- ---- Cruzeiro (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(22, 'Cruzeiro', 'escudos/cruzeiro.webp', 'Brasil', 'Clube');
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

-- ---- Fluminense (Clube, Brasil) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(23, 'Fluminense', 'escudos/fluminense.webp', 'Brasil', 'Clube');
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

-- ---- Atlético-MG (Clube, Brasil) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(24, 'Atlético-MG', 'escudos/atletico_mg.webp', 'Brasil', 'Clube');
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

-- ---- Bahia (Clube, Brasil) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(25, 'Bahia', 'escudos/bahia.webp', 'Brasil', 'Clube');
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

-- ---- Botafogo (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(26, 'Botafogo', 'escudos/botafogo.webp', 'Brasil', 'Clube');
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

-- ---- Coritiba (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(27, 'Coritiba', 'escudos/coritiba.webp', 'Brasil', 'Clube');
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

-- ---- Vitória (Clube, Brasil) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(28, 'Vitória', 'escudos/vitoria.webp', 'Brasil', 'Clube');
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

-- ---- Mirassol (Clube, Brasil) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(29, 'Mirassol', 'escudos/mirassol.webp', 'Brasil', 'Clube');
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

-- ---- Vasco da Gama (Clube, Brasil) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(30, 'Vasco da Gama', 'escudos/vasco_da_gama.webp', 'Brasil', 'Clube');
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

-- ---- Internacional (Clube, Brasil) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(31, 'Internacional', 'escudos/internacional.webp', 'Brasil', 'Clube');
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

-- ---- Grêmio (Clube, Brasil) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(32, 'Grêmio', 'escudos/gremio.webp', 'Brasil', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0D80BF' WHERE id_time_real = 32;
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

-- ---- Remo (Clube, Brasil) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(33, 'Remo', 'escudos/remo.webp', 'Brasil', 'Clube');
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

-- ---- Chapecoense (Clube, Brasil) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(34, 'Chapecoense', 'escudos/chapecoense.webp', 'Brasil', 'Clube');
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

-- ---- Chelsea (Clube, Inglaterra) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(35, 'Chelsea', 'escudos/chelsea.webp', 'Inglaterra', 'Clube');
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

-- ---- Liverpool (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(36, 'Liverpool', 'escudos/liverpool.webp', 'Inglaterra', 'Clube');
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

-- ---- Manchester United (Clube, Inglaterra) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(37, 'Manchester United', 'escudos/manchester_united.webp', 'Inglaterra', 'Clube');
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

-- ---- Tottenham (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(38, 'Tottenham', 'escudos/tottenham.webp', 'Inglaterra', 'Clube');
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

-- ---- Newcastle (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(39, 'Newcastle', 'escudos/newcastle.webp', 'Inglaterra', 'Clube');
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

-- ---- Brighton (Clube, Inglaterra) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(40, 'Brighton', 'escudos/brighton.webp', 'Inglaterra', 'Clube');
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

-- ---- Brentford (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(41, 'Brentford', 'escudos/brentford.webp', 'Inglaterra', 'Clube');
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

-- ---- Aston Villa (Clube, Inglaterra) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(42, 'Aston Villa', 'escudos/aston_villa.webp', 'Inglaterra', 'Clube');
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
(42, 'John McGinn', 'MD', 80),
(42, 'Alejandro Garnacho', 'PE', 79),
(42, 'Tammy Abraham', 'ATA', 77);

-- ---- Bournemouth (Clube, Inglaterra) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(43, 'Bournemouth', 'escudos/bournemouth.webp', 'Inglaterra', 'Clube');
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

-- ---- Crystal Palace (Clube, Inglaterra) -----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(44, 'Crystal Palace', 'escudos/crystal_palace.webp', 'Inglaterra', 'Clube');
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

-- ---- Nottingham Forest (Clube, Inglaterra) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(45, 'Nottingham Forest', 'escudos/nottingham_forest.webp', 'Inglaterra', 'Clube');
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

-- ---- Sunderland (Clube, Inglaterra) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(46, 'Sunderland', 'escudos/sunderland.webp', 'Inglaterra', 'Clube');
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

-- ---- Leeds United (Clube, Inglaterra) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(47, 'Leeds United', 'escudos/leeds_united.webp', 'Inglaterra', 'Clube');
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

-- ---- Everton (Clube, Inglaterra) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(48, 'Everton', 'escudos/everton.webp', 'Inglaterra', 'Clube');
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

-- ---- Fulham (Clube, Inglaterra) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(49, 'Fulham', 'escudos/fulham.webp', 'Inglaterra', 'Clube');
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

-- ---- Ipswich Town (Clube, Inglaterra) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(50, 'Ipswich Town', 'escudos/ipswich_town.webp', 'Inglaterra', 'Clube');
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

-- ---- Coventry City (Clube, Inglaterra) ------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(51, 'Coventry City', 'escudos/coventry_city.webp', 'Inglaterra', 'Clube');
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

-- ---- Hull City (Clube, Inglaterra) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(52, 'Hull City', 'escudos/hull_city.webp', 'Inglaterra', 'Clube');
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

-- ---- Atlético de Madrid (Clube, Espanha) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(53, 'Atlético de Madrid', 'escudos/atletico_de_madrid.webp', 'Espanha', 'Clube');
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

-- ---- Villarreal (Clube, Espanha) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(54, 'Villarreal', 'escudos/villarreal.webp', 'Espanha', 'Clube');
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

-- ---- Real Sociedad (Clube, Espanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(55, 'Real Sociedad', 'escudos/real_sociedad.webp', 'Espanha', 'Clube');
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

-- ---- Real Betis (Clube, Espanha) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(56, 'Real Betis', 'escudos/real_betis.webp', 'Espanha', 'Clube');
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

-- ---- Athletic Bilbao (Clube, Espanha) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(57, 'Athletic Bilbao', 'escudos/athletic_bilbao.webp', 'Espanha', 'Clube');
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

-- ---- Celta de Vigo (Clube, Espanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(58, 'Celta de Vigo', 'escudos/celta_de_vigo.webp', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#8AC3EE' WHERE id_time_real = 58;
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

-- ---- Sevilla (Clube, Espanha) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(59, 'Sevilla', 'escudos/sevilla.webp', 'Espanha', 'Clube');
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

-- ---- Valencia (Clube, Espanha) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(60, 'Valencia', 'escudos/valencia.webp', 'Espanha', 'Clube');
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

-- ---- Espanyol (Clube, Espanha) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(61, 'Espanyol', 'escudos/espanyol.webp', 'Espanha', 'Clube');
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

-- ---- Deportivo La Coruña (Clube, Espanha) ---------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(62, 'Deportivo La Coruña', 'escudos/deportivo_la_coruna.webp', 'Espanha', 'Clube');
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

-- ---- Racing Santander (Clube, Espanha) ------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(63, 'Racing Santander', 'escudos/racing_santander.webp', 'Espanha', 'Clube');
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

-- ---- Rayo Vallecano (Clube, Espanha) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(64, 'Rayo Vallecano', 'escudos/rayo_vallecano.webp', 'Espanha', 'Clube');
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

-- ---- Levante (Clube, Espanha) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(65, 'Levante', 'escudos/levante.webp', 'Espanha', 'Clube');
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

-- ---- Getafe (Clube, Espanha) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(66, 'Getafe', 'escudos/getafe.webp', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#005999' WHERE id_time_real = 66;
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

-- ---- Osasuna (Clube, Espanha) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(67, 'Osasuna', 'escudos/osasuna.webp', 'Espanha', 'Clube');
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

-- ---- Alavés (Clube, Espanha) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(68, 'Alavés', 'escudos/alaves.webp', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#0761AF' WHERE id_time_real = 68;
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

-- ---- Elche (Clube, Espanha) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(69, 'Elche', 'escudos/elche.webp', 'Espanha', 'Clube');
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

-- ---- Málaga (Clube, Espanha) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(70, 'Málaga', 'escudos/malaga.webp', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#5AB4E5' WHERE id_time_real = 70;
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

-- ---- Juventus (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(71, 'Juventus', 'escudos/juventus.webp', 'Itália', 'Clube');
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

-- ---- Como (Clube, Itália) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(72, 'Como', 'escudos/como.webp', 'Itália', 'Clube');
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

-- ---- Napoli (Clube, Itália) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(73, 'Napoli', 'escudos/napoli.webp', 'Itália', 'Clube');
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

-- ---- Atalanta (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(74, 'Atalanta', 'escudos/atalanta.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1E71B8' WHERE id_time_real = 74;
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
(74, 'Nicola Zalewski', 'ME', 78);

-- ---- Roma (Clube, Itália) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(75, 'Roma', 'escudos/roma.webp', 'Itália', 'Clube');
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

-- ---- Fiorentina (Clube, Itália) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(76, 'Fiorentina', 'escudos/fiorentina.webp', 'Itália', 'Clube');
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

-- ---- Lazio (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(77, 'Lazio', 'escudos/lazio.webp', 'Itália', 'Clube');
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

-- ---- Bologna (Clube, Itália) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(78, 'Bologna', 'escudos/bologna.webp', 'Itália', 'Clube');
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

-- ---- Sassuolo (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(79, 'Sassuolo', 'escudos/sassuolo.webp', 'Itália', 'Clube');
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

-- ---- Torino (Clube, Itália) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(80, 'Torino', 'escudos/torino.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#881F19' WHERE id_time_real = 80;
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

-- ---- Genoa (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(81, 'Genoa', 'escudos/genoa.webp', 'Itália', 'Clube');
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

-- ---- Udinese (Clube, Itália) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(82, 'Udinese', 'escudos/udinese.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#1C1C1C' WHERE id_time_real = 82;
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

-- ---- Parma (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(83, 'Parma', 'escudos/parma.webp', 'Itália', 'Clube');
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

-- ---- Cagliari (Clube, Itália) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(84, 'Cagliari', 'escudos/cagliari.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#A6192E' WHERE id_time_real = 84;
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

-- ---- Venezia (Clube, Itália) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(85, 'Venezia', 'escudos/venezia.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#1C1C1C' WHERE id_time_real = 85;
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

-- ---- Frosinone (Clube, Itália) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(86, 'Frosinone', 'escudos/frosinone.webp', 'Itália', 'Clube');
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

-- ---- Monza (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(87, 'Monza', 'escudos/monza.webp', 'Itália', 'Clube');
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
(87, 'Idrissa Touré', 'MD', 70);

-- ---- Lecce (Clube, Itália) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(88, 'Lecce', 'escudos/lecce.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD200' WHERE id_time_real = 88;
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

-- ---- Monaco (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(89, 'Monaco', 'escudos/monaco.webp', 'França', 'Clube');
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

-- ---- Strasbourg (Clube, França) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(90, 'Strasbourg', 'escudos/strasbourg.webp', 'França', 'Clube');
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

-- ---- Lyon (Clube, França) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(91, 'Lyon', 'escudos/lyon.webp', 'França', 'Clube');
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

-- ---- Rennes (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(92, 'Rennes', 'escudos/rennes.webp', 'França', 'Clube');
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
(92, 'Ludovic Blas', 'MD', 78),
(92, 'Mousa Al-Tamari', 'PD', 77),
(92, 'Eliezer Mayenda', 'ATA', 74),
(92, 'Boulaye Dia', 'ATA', 76);

-- ---- Lille (Clube, França) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(93, 'Lille', 'escudos/lille.webp', 'França', 'Clube');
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

-- ---- Lens (Clube, França) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(94, 'Lens', 'escudos/lens.webp', 'França', 'Clube');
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

-- ---- Paris FC (Clube, França) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(95, 'Paris FC', 'escudos/paris_fc.webp', 'França', 'Clube');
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

-- ---- Olympique de Marseille (Clube, França) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(96, 'Olympique de Marseille', 'escudos/olympique_de_marseille.webp', 'França', 'Clube');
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

-- ---- Nice (Clube, França) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(97, 'Nice', 'escudos/nice.webp', 'França', 'Clube');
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

-- ---- Toulouse (Clube, França) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(98, 'Toulouse', 'escudos/toulouse.webp', 'França', 'Clube');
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
(98, 'Aron Dønnum', 'MD', 75),
(98, 'Santiago Hidalgo', 'ATA', 72),
(98, 'Casper Tengstedt', 'ATA', 72),
(98, 'Jacen Russell-Rowe', 'ATA', 71);

-- ---- Lorient (Clube, França) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(99, 'Lorient', 'escudos/lorient.webp', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#F58220' WHERE id_time_real = 99;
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
(99, 'Théo Le Bris', 'MD', 72),
(99, 'Aiyegun Tosin', 'ATA', 72),
(99, 'Panos Katseris', 'MD', 70),
(99, 'Isak Jensen', 'PE', 70),
(99, 'Mohamed Bamba', 'ATA', 70);

-- ---- Auxerre (Clube, França) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(100, 'Auxerre', 'escudos/auxerre.webp', 'França', 'Clube');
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

-- ---- Brest (Clube, França) ------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(101, 'Brest', 'escudos/brest.webp', 'França', 'Clube');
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

-- ---- Angers (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(102, 'Angers', 'escudos/angers.webp', 'França', 'Clube');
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

-- ---- Le Havre (Clube, França) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(103, 'Le Havre', 'escudos/le_havre.webp', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#80BFFF' WHERE id_time_real = 103;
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

-- ---- Troyes (Clube, França) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(104, 'Troyes', 'escudos/troyes.webp', 'França', 'Clube');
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
(104, 'Hugo Picard', 'ME', 70),
(104, 'Merwan Ifnaoui', 'PD', 69),
(104, 'Timothé Nkada', 'ATA', 68),
(104, 'Renaud Ripart', 'ATA', 68);

-- ---- Le Mans (Clube, França) ----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(105, 'Le Mans', 'escudos/le_mans.webp', 'França', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E30613' WHERE id_time_real = 105;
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

-- ---- Borussia Dortmund (Clube, Alemanha) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(106, 'Borussia Dortmund', 'escudos/borussia_dortmund.webp', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#FDE100' WHERE id_time_real = 106;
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

-- ---- Bayer Leverkusen (Clube, Alemanha) -----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(107, 'Bayer Leverkusen', 'escudos/bayer_leverkusen.webp', 'Alemanha', 'Clube');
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

-- ---- RB Leipzig (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(108, 'RB Leipzig', 'escudos/rb_leipzig.webp', 'Alemanha', 'Clube');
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

-- ---- Stuttgart (Clube, Alemanha) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(109, 'Stuttgart', 'escudos/stuttgart.webp', 'Alemanha', 'Clube');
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

-- ---- Eintracht Frankfurt (Clube, Alemanha) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(110, 'Eintracht Frankfurt', 'escudos/eintracht_frankfurt.webp', 'Alemanha', 'Clube');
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

-- ---- Hoffenheim (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(111, 'Hoffenheim', 'escudos/hoffenheim.webp', 'Alemanha', 'Clube');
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

-- ---- Freiburg (Clube, Alemanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(112, 'Freiburg', 'escudos/freiburg.webp', 'Alemanha', 'Clube');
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

-- ---- Köln (Clube, Alemanha) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(113, 'Köln', 'escudos/koln.webp', 'Alemanha', 'Clube');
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

-- ---- Augsburg (Clube, Alemanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(114, 'Augsburg', 'escudos/augsburg.webp', 'Alemanha', 'Clube');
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

-- ---- Mainz 05 (Clube, Alemanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(115, 'Mainz 05', 'escudos/mainz_05.webp', 'Alemanha', 'Clube');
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

-- ---- Hamburger SV (Clube, Alemanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(116, 'Hamburger SV', 'escudos/hamburger_sv.webp', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#F2F2F2' WHERE id_time_real = 116;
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

-- ---- Borussia Mönchengladbach (Clube, Alemanha) ---------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(117, 'Borussia Mönchengladbach', 'escudos/borussia_monchengladbach.webp', 'Alemanha', 'Clube');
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

-- ---- Werder Bremen (Clube, Alemanha) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(118, 'Werder Bremen', 'escudos/werder_bremen.webp', 'Alemanha', 'Clube');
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

-- ---- Union Berlin (Clube, Alemanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(119, 'Union Berlin', 'escudos/union_berlin.webp', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#EB1923' WHERE id_time_real = 119;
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
(119, 'Robert Skov', 'ME', 72);

-- ---- Schalke 04 (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(120, 'Schalke 04', 'escudos/schalke_04.webp', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#004D9D' WHERE id_time_real = 120;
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
(120, 'Junior Dina Ebimbe', 'MD', 72);

-- ---- Elversberg (Clube, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(121, 'Elversberg', 'escudos/elversberg.webp', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1C1C1C' WHERE id_time_real = 121;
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

-- ---- Paderborn 07 (Clube, Alemanha) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(122, 'Paderborn 07', 'escudos/paderborn_07.webp', 'Alemanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-4-3', cor_principal = '#005CA9' WHERE id_time_real = 122;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Bundesliga') WHERE id_time_real = 122;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(122, 'Markus Schubert', 'GOL', 66),
(122, 'Nahuel Noll', 'GOL', 66),
(122, 'Ruben Müller', 'MD', 63),
(122, 'Raphael Obermair', 'ME', 66),
(122, 'Felix Götze', 'ZAG', 66),
(122, 'Tjark Scheller', 'ZAG', 65),
(122, 'Marcel Hoffmeier', 'ZAG', 66),
(122, 'Santiago Castañeda', 'VOL', 67),
(122, 'Laurin Ulrich', 'MC', 65),
(122, 'Sebastian Klaas', 'MC', 65),
(122, 'Luka Duric', 'MC', 63),
(122, 'Marvin Pieringer', 'ATA', 67),
(122, 'Rayan Philippe', 'PD', 66),
(122, 'Laurin Curda', 'MD', 65),
(122, 'Gabriel Vidovic', 'PE', 65),
(122, 'Steffen Tigges', 'ATA', 65);

-- ---- Inglaterra (Selecao, Inglaterra) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(123, 'Inglaterra', 'escudos/inglaterra.webp', 'Inglaterra', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 123;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 123;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(123, 'Jordan Pickford', 'GOL', 83),
(123, 'Dean Henderson', 'GOL', 82),
(123, 'Reece James', 'LD', 84),
(123, 'Nico O''Reilly', 'LE', 82),
(123, 'Marc Guéhi', 'ZAG', 84),
(123, 'John Stones', 'ZAG', 83),
(123, 'Jarell Quansah', 'ZAG', 80),
(123, 'Declan Rice', 'MC', 88),
(123, 'Jude Bellingham', 'MAT', 90),
(123, 'Elliot Anderson', 'VOL', 84),
(123, 'Morgan Rogers', 'MAT', 84),
(123, 'Eberechi Eze', 'MAT', 84),
(123, 'Harry Kane', 'ATA', 90),
(123, 'Bukayo Saka', 'PD', 87),
(123, 'Anthony Gordon', 'PE', 82),
(123, 'Marcus Rashford', 'PE', 82);

-- ---- Alemanha (Selecao, Alemanha) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(124, 'Alemanha', 'escudos/alemanha.webp', 'Alemanha', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 124;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 124;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(124, 'Manuel Neuer', 'GOL', 82),
(124, 'Oliver Baumann', 'GOL', 80),
(124, 'David Raum', 'LE', 81),
(124, 'Nathaniel Brown', 'LE', 81),
(124, 'Nico Schlotterbeck', 'ZAG', 84),
(124, 'Jonathan Tah', 'ZAG', 87),
(124, 'Antonio Rüdiger', 'ZAG', 83),
(124, 'Joshua Kimmich', 'VOL', 87),
(124, 'Aleksandar Pavlović', 'VOL', 83),
(124, 'Florian Wirtz', 'MAT', 87),
(124, 'Jamal Musiala', 'MAT', 86),
(124, 'Angelo Stiller', 'VOL', 82),
(124, 'Kai Havertz', 'ATA', 82),
(124, 'Nick Woltemade', 'ATA', 82),
(124, 'Leroy Sané', 'PD', 82),
(124, 'Deniz Undav', 'ATA', 81);

-- ---- Espanha (Selecao, Espanha) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(125, 'Espanha', 'escudos/espanha.webp', 'Espanha', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C60B1E' WHERE id_time_real = 125;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 125;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(125, 'David Raya', 'GOL', 87),
(125, 'Joan García', 'GOL', 86),
(125, 'Pedro Porro', 'LD', 82),
(125, 'Marc Cucurella', 'LE', 86),
(125, 'Pau Cubarsí', 'ZAG', 86),
(125, 'Eric García', 'ZAG', 85),
(125, 'Aymeric Laporte', 'ZAG', 81),
(125, 'Rodri', 'VOL', 90),
(125, 'Pedri', 'MC', 90),
(125, 'Martín Zubimendi', 'VOL', 84),
(125, 'Fabián Ruiz', 'MC', 86),
(125, 'Dani Olmo', 'MAT', 84),
(125, 'Lamine Yamal', 'PD', 90),
(125, 'Nico Williams', 'PE', 85),
(125, 'Ferran Torres', 'ATA', 84),
(125, 'Mikel Oyarzabal', 'ATA', 83);

-- ---- Argentina (Selecao, Argentina) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(126, 'Argentina', 'escudos/argentina.webp', 'Argentina', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#75AADB' WHERE id_time_real = 126;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 126;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(126, 'Emiliano Martínez', 'GOL', 85),
(126, 'Gerónimo Rulli', 'GOL', 80),
(126, 'Nahuel Molina', 'LD', 79),
(126, 'Nicolás Tagliafico', 'LE', 79),
(126, 'Cristian Romero', 'ZAG', 85),
(126, 'Lisandro Martínez', 'ZAG', 83),
(126, 'Marcos Senesi', 'ZAG', 79),
(126, 'Enzo Fernández', 'MC', 87),
(126, 'Alexis Mac Allister', 'MC', 86),
(126, 'Rodrigo De Paul', 'MC', 82),
(126, 'Nico Paz', 'MAT', 84),
(126, 'Giovani Lo Celso', 'MAT', 80),
(126, 'Lionel Messi', 'PD', 86),
(126, 'Julián Alvarez', 'ATA', 87),
(126, 'Lautaro Martínez', 'ATA', 88),
(126, 'Giuliano Simeone', 'PD', 80);

-- ---- Noruega (Selecao, Noruega) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(127, 'Noruega', 'escudos/noruega.webp', 'Noruega', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#BA0C2F' WHERE id_time_real = 127;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 127;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(127, 'Ørjan Nyland', 'GOL', 72),
(127, 'Egil Selvik', 'GOL', 72),
(127, 'Julian Ryerson', 'LD', 80),
(127, 'David Møller Wolfe', 'LE', 73),
(127, 'Kristoffer Ajer', 'ZAG', 77),
(127, 'Torbjørn Heggem', 'ZAG', 77),
(127, 'Leo Østigård', 'ZAG', 77),
(127, 'Martin Ødegaard', 'MAT', 86),
(127, 'Sander Berge', 'VOL', 79),
(127, 'Fredrik Aursnes', 'MC', 78),
(127, 'Kristian Thorstvedt', 'MC', 76),
(127, 'Patrick Berg', 'VOL', 75),
(127, 'Erling Haaland', 'ATA', 91),
(127, 'Alexander Sørloth', 'ATA', 80),
(127, 'Antonio Nusa', 'PE', 79),
(127, 'Jørgen Strand Larsen', 'ATA', 79);

-- ---- Bélgica (Selecao, Bélgica) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(128, 'Bélgica', 'escudos/belgica.webp', 'Bélgica', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#E30613' WHERE id_time_real = 128;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 128;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(128, 'Thibaut Courtois', 'GOL', 90),
(128, 'Senne Lammens', 'GOL', 79),
(128, 'Timothy Castagne', 'LD', 77),
(128, 'Maxim De Cuyper', 'LE', 77),
(128, 'Arthur Theate', 'ZAG', 79),
(128, 'Zeno Debast', 'ZAG', 78),
(128, 'Koni De Winter', 'ZAG', 78),
(128, 'Kevin De Bruyne', 'MAT', 85),
(128, 'Charles De Ketelaere', 'MAT', 83),
(128, 'Amadou Onana', 'VOL', 81),
(128, 'Youri Tielemans', 'MC', 81),
(128, 'Alexis Saelemaekers', 'MD', 80),
(128, 'Jérémy Doku', 'PE', 84),
(128, 'Leandro Trossard', 'PE', 81),
(128, 'Romelu Lukaku', 'ATA', 80),
(128, 'Dodi Lukébakio', 'PD', 78);

-- ---- Senegal (Selecao, Senegal) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(129, 'Senegal', 'escudos/senegal.webp', 'Senegal', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#00853F' WHERE id_time_real = 129;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 129;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(129, 'Edouard Mendy', 'GOL', 80),
(129, 'Yehvann Diouf', 'GOL', 77),
(129, 'El Hadji Malick Diouf', 'LE', 76),
(129, 'Ismail Jakobs', 'LE', 75),
(129, 'Kalidou Koulibaly', 'ZAG', 79),
(129, 'Moussa Niakhaté', 'ZAG', 79),
(129, 'Mamadou Sarr', 'ZAG', 75),
(129, 'Pape Gueye', 'MC', 81),
(129, 'Lamine Camara', 'MC', 80),
(129, 'Pape Matar Sarr', 'MC', 79),
(129, 'Habib Diarra', 'MC', 78),
(129, 'Idrissa Gueye', 'VOL', 76),
(129, 'Iliman Ndiaye', 'PE', 82),
(129, 'Ismaïla Sarr', 'PD', 81),
(129, 'Nicolas Jackson', 'ATA', 80),
(129, 'Sadio Mané', 'PE', 80);

-- ---- Marrocos (Selecao, Marrocos) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(130, 'Marrocos', 'escudos/marrocos.webp', 'Marrocos', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#C1272D' WHERE id_time_real = 130;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 130;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(130, 'Yassine Bounou', 'GOL', 82),
(130, 'Munir El Kajoui', 'GOL', 72),
(130, 'Achraf Hakimi', 'LD', 88),
(130, 'Noussair Mazraoui', 'LD', 78),
(130, 'Anass Salah-Eddine', 'LE', 75),
(130, 'Issa Diop', 'ZAG', 75),
(130, 'Chadi Riad', 'ZAG', 74),
(130, 'Ismael Saibari', 'MAT', 83),
(130, 'Sofyan Amrabat', 'VOL', 78),
(130, 'Neil El Aynaoui', 'MC', 78),
(130, 'Bilal El Khannouss', 'MAT', 78),
(130, 'Azzedine Ounahi', 'MC', 77),
(130, 'Brahim Díaz', 'PD', 82),
(130, 'Ayoub El Kaabi', 'ATA', 77),
(130, 'Chemsdine Talbi', 'PD', 75),
(130, 'Soufiane Rahimi', 'ATA', 74);

-- ---- Croácia (Selecao, Croácia) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(131, 'Croácia', 'escudos/croacia.webp', 'Croácia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E30613' WHERE id_time_real = 131;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 131;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(131, 'Dominik Livakovic', 'GOL', 78),
(131, 'Dominik Kotarski', 'GOL', 75),
(131, 'Josip Stanisic', 'LD', 81),
(131, 'Joško Gvardiol', 'LE', 85),
(131, 'Luka Vuskovic', 'ZAG', 78),
(131, 'Josip Sutalo', 'ZAG', 77),
(131, 'Marin Pongracic', 'ZAG', 77),
(131, 'Luka Modrić', 'MC', 82),
(131, 'Mateo Kovacic', 'MC', 81),
(131, 'Martin Baturina', 'MAT', 80),
(131, 'Mario Pašalić', 'MC', 79),
(131, 'Petar Sučić', 'MC', 78),
(131, 'Andrej Kramaric', 'ATA', 79),
(131, 'Ante Budimir', 'ATA', 79),
(131, 'Ivan Perisic', 'PD', 77),
(131, 'Petar Musa', 'ATA', 76);

-- ---- Costa do Marfim (Selecao, Costa do Marfim) ---------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(132, 'Costa do Marfim', 'escudos/costa_do_marfim.webp', 'Costa do Marfim', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F77F00' WHERE id_time_real = 132;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 132;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(132, 'Yahia Fofana', 'GOL', 76),
(132, 'Alban Lafont', 'GOL', 75),
(132, 'Wilfried Singo', 'LD', 79),
(132, 'Ghislain Konan', 'LE', 74),
(132, 'Evan Ndicka', 'ZAG', 82),
(132, 'Ousmane Diomande', 'ZAG', 79),
(132, 'Odilon Kossounou', 'ZAG', 79),
(132, 'Franck Kessié', 'MC', 79),
(132, 'Ibrahim Sangaré', 'VOL', 79),
(132, 'Seko Fofana', 'MC', 78),
(132, 'Christ Inao Oulaï', 'MC', 76),
(132, 'Amad Diallo', 'PD', 81),
(132, 'Yan Diomande', 'PD', 79),
(132, 'Ange-Yoan Bonny', 'ATA', 79),
(132, 'Nicolas Pépé', 'PD', 79),
(132, 'Simon Adingra', 'PE', 77);

-- ---- Suécia (Selecao, Suécia) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(133, 'Suécia', 'escudos/suecia.webp', 'Suécia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FECC00' WHERE id_time_real = 133;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 133;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(133, 'Viktor Johansson', 'GOL', 75),
(133, 'Jacob Widell Zetterström', 'GOL', 70),
(133, 'Daniel Svensson', 'LE', 78),
(133, 'Gabriel Gudmundsson', 'LE', 76),
(133, 'Isak Hien', 'ZAG', 81),
(133, 'Victor Lindelöf', 'ZAG', 78),
(133, 'Gustaf Lagerbielke', 'ZAG', 75),
(133, 'Yasin Ayari', 'MC', 79),
(133, 'Lucas Bergvall', 'MC', 78),
(133, 'Jesper Karlström', 'VOL', 76),
(133, 'Mattias Svanberg', 'MC', 76),
(133, 'Benjamin Nygren', 'MAT', 76),
(133, 'Alexander Isak', 'ATA', 87),
(133, 'Viktor Gyökeres', 'ATA', 85),
(133, 'Anthony Elanga', 'PD', 80),
(133, 'Alexander Bernhardsson', 'PD', 72);

-- ---- Uruguai (Selecao, Uruguai) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(134, 'Uruguai', 'escudos/uruguai.webp', 'Uruguai', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#5CBFEB' WHERE id_time_real = 134;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 134;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(134, 'Sergio Rochet', 'GOL', 77),
(134, 'Santiago Mele', 'GOL', 74),
(134, 'Guillermo Varela', 'LD', 74),
(134, 'Mathías Olivera', 'LE', 80),
(134, 'Ronald Araújo', 'ZAG', 82),
(134, 'José María Giménez', 'ZAG', 81),
(134, 'Santiago Bueno', 'ZAG', 77),
(134, 'Federico Valverde', 'MC', 87),
(134, 'Giorgian de Arrascaeta', 'MAT', 83),
(134, 'Manuel Ugarte', 'VOL', 79),
(134, 'Rodrigo Bentancur', 'VOL', 79),
(134, 'Nicolás de la Cruz', 'MC', 80),
(134, 'Rodrigo Zalazar', 'MAT', 79),
(134, 'Darwin Núñez', 'ATA', 81),
(134, 'Agustín Canobbio', 'PD', 77),
(134, 'Brian Rodríguez', 'PE', 75);

-- ---- Suíça (Selecao, Suíça) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(135, 'Suíça', 'escudos/suica.webp', 'Suíça', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#D52B1E' WHERE id_time_real = 135;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 135;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(135, 'Gregor Kobel', 'GOL', 87),
(135, 'Marvin Keller', 'GOL', 74),
(135, 'Silvan Widmer', 'LD', 74),
(135, 'Ricardo Rodríguez', 'LE', 76),
(135, 'Manuel Akanji', 'ZAG', 83),
(135, 'Nico Elvedi', 'ZAG', 77),
(135, 'Luca Jaquez', 'ZAG', 75),
(135, 'Granit Xhaka', 'VOL', 83),
(135, 'Denis Zakaria', 'VOL', 81),
(135, 'Ardon Jashari', 'VOL', 79),
(135, 'Remo Freuler', 'MC', 78),
(135, 'Johan Manzambi', 'MAT', 77),
(135, 'Dan Ndoye', 'PD', 80),
(135, 'Rubén Vargas', 'PE', 79),
(135, 'Breel Embolo', 'ATA', 78),
(135, 'Noah Okafor', 'PE', 77);

-- ---- Turquia (Selecao, Turquia) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(136, 'Turquia', 'escudos/turquia.webp', 'Turquia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#E30A17' WHERE id_time_real = 136;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 136;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(136, 'Uğurcan Çakır', 'GOL', 81),
(136, 'Altay Bayındır', 'GOL', 74),
(136, 'Zeki Çelik', 'LD', 77),
(136, 'Ferdi Kadıoğlu', 'LE', 80),
(136, 'Merih Demiral', 'ZAG', 80),
(136, 'Abdülkerim Bardakcı', 'ZAG', 77),
(136, 'Ozan Kabak', 'ZAG', 77),
(136, 'Hakan Çalhanoğlu', 'VOL', 86),
(136, 'Arda Güler', 'MAT', 83),
(136, 'Orkun Kökçü', 'MC', 81),
(136, 'Can Uzun', 'MAT', 80),
(136, 'İsmail Yüksek', 'VOL', 77),
(136, 'Kenan Yıldız', 'PE', 85),
(136, 'Kerem Aktürkoğlu', 'PE', 80),
(136, 'Barış Alper Yılmaz', 'PE', 79),
(136, 'Yunus Akgün', 'PD', 78);

-- ---- Japão (Selecao, Japão) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(137, 'Japão', 'escudos/japao.webp', 'Japão', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-4-3', cor_principal = '#0A2A8C' WHERE id_time_real = 137;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 137;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(137, 'Zion Suzuki', 'GOL', 77),
(137, 'Keisuke Osako', 'GOL', 70),
(137, 'Yukinari Sugawara', 'LD', 73),
(137, 'Hiroki Ito', 'ZAG', 78),
(137, 'Ko Itakura', 'ZAG', 77),
(137, 'Takehiro Tomiyasu', 'ZAG', 77),
(137, 'Tsuyoshi Watanabe', 'ZAG', 75),
(137, 'Daichi Kamada', 'MC', 79),
(137, 'Kaishu Sano', 'VOL', 78),
(137, 'Ao Tanaka', 'MC', 77),
(137, 'Takefusa Kubo', 'PD', 82),
(137, 'Ritsu Doan', 'PD', 79),
(137, 'Daizen Maeda', 'PE', 78),
(137, 'Keito Nakamura', 'PE', 77),
(137, 'Ayase Ueda', 'ATA', 77),
(137, 'Yuito Suzuki', 'ATA', 76);

-- ---- Estados Unidos (Selecao, Estados Unidos) -----------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(138, 'Estados Unidos', 'escudos/estados_unidos.webp', 'Estados Unidos', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 138;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 138;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(138, 'Matt Turner', 'GOL', 74),
(138, 'Matt Freese', 'GOL', 72),
(138, 'Sergiño Dest', 'LD', 77),
(138, 'Antonee Robinson', 'LE', 80),
(138, 'Chris Richards', 'ZAG', 79),
(138, 'Mark McKenzie', 'ZAG', 76),
(138, 'Auston Trusty', 'ZAG', 75),
(138, 'Tyler Adams', 'VOL', 80),
(138, 'Malik Tillman', 'MAT', 81),
(138, 'Weston McKennie', 'MC', 79),
(138, 'Giovanni Reyna', 'MAT', 76),
(138, 'Brenden Aaronson', 'MAT', 76),
(138, 'Christian Pulisic', 'PD', 84),
(138, 'Folarin Balogun', 'ATA', 80),
(138, 'Ricardo Pepi', 'ATA', 77),
(138, 'Álex Zendejas', 'PD', 74);

-- ---- Áustria (Selecao, Áustria) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(139, 'Áustria', 'escudos/austria.webp', 'Áustria', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#ED2939' WHERE id_time_real = 139;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 139;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(139, 'Patrick Pentz', 'GOL', 74),
(139, 'Alexander Schlager', 'GOL', 70),
(139, 'Konrad Laimer', 'LD', 84),
(139, 'Phillipp Mwene', 'LE', 73),
(139, 'Kevin Danso', 'ZAG', 79),
(139, 'David Alaba', 'ZAG', 78),
(139, 'Philipp Lienhart', 'ZAG', 78),
(139, 'Xaver Schlager', 'MC', 80),
(139, 'Marcel Sabitzer', 'MC', 79),
(139, 'Nicolas Seiwald', 'VOL', 79),
(139, 'Romano Schmid', 'MAT', 75),
(139, 'Florian Grillitsch', 'VOL', 74),
(139, 'Marko Arnautovic', 'ATA', 76),
(139, 'Michael Gregoritsch', 'ATA', 74),
(139, 'Patrick Wimmer', 'PD', 74),
(139, 'Alexander Prass', 'ME', 74);

-- ---- Colômbia (Selecao, Colômbia) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(140, 'Colômbia', 'escudos/colombia.webp', 'Colômbia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#FCD116' WHERE id_time_real = 140;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 140;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(140, 'Álvaro Montero', 'GOL', 74),
(140, 'Camilo Vargas', 'GOL', 74),
(140, 'Daniel Muñoz', 'LD', 81),
(140, 'Johan Mojica', 'LE', 74),
(140, 'Jhon Lucumí', 'ZAG', 80),
(140, 'Davinson Sánchez', 'ZAG', 79),
(140, 'Yerry Mina', 'ZAG', 76),
(140, 'Richard Ríos', 'VOL', 80),
(140, 'James Rodríguez', 'MAT', 80),
(140, 'Jefferson Lerma', 'VOL', 78),
(140, 'Jorge Carrascal', 'MAT', 78),
(140, 'Kevin Castaño', 'VOL', 75),
(140, 'Luis Díaz', 'PE', 88),
(140, 'Jhon Arias', 'PD', 81),
(140, 'Cucho Hernández', 'ATA', 79),
(140, 'Luis Suárez', 'ATA', 77);

-- ---- México (Selecao, México) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(141, 'México', 'escudos/mexico.webp', 'México', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#006847' WHERE id_time_real = 141;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 141;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(141, 'Raúl Rangel', 'GOL', 74),
(141, 'Guillermo Ochoa', 'GOL', 73),
(141, 'Jorge Sánchez', 'LD', 73),
(141, 'Jesús Gallardo', 'LE', 72),
(141, 'Johan Vásquez', 'ZAG', 78),
(141, 'César Montes', 'ZAG', 76),
(141, 'Israel Reyes', 'ZAG', 74),
(141, 'Edson Álvarez', 'VOL', 80),
(141, 'Álvaro Fidalgo', 'MC', 76),
(141, 'Érik Lira', 'VOL', 75),
(141, 'Orbelín Pineda', 'MC', 75),
(141, 'Obed Vargas', 'MC', 74),
(141, 'Santiago Giménez', 'ATA', 77),
(141, 'Raúl Jiménez', 'ATA', 76),
(141, 'Alexis Vega', 'PE', 75),
(141, 'Julián Quiñones', 'ATA', 75);

-- ---- Argélia (Selecao, Argélia) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(142, 'Argélia', 'escudos/argelia.webp', 'Argélia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 142;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 142;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(142, 'Luca Zidane', 'GOL', 70),
(142, 'Oussama Benbout', 'GOL', 70),
(142, 'Rafik Belghali', 'LD', 74),
(142, 'Rayan Aït-Nouri', 'LE', 78),
(142, 'Ramy Bensebaini', 'ZAG', 78),
(142, 'Aïssa Mandi', 'ZAG', 76),
(142, 'Mohamed Amine Tougai', 'ZAG', 73),
(142, 'Ibrahim Maza', 'MAT', 78),
(142, 'Nabil Bentaleb', 'VOL', 77),
(142, 'Hicham Boudaoui', 'MC', 77),
(142, 'Houssem Aouar', 'MAT', 76),
(142, 'Ramiz Zerrouki', 'VOL', 75),
(142, 'Amine Gouiri', 'ATA', 81),
(142, 'Riyad Mahrez', 'PD', 79),
(142, 'Mohamed Amoura', 'PE', 77),
(142, 'Anis Hadj Moussa', 'PD', 77);

-- ---- Tchéquia (Selecao, Tchéquia) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(143, 'Tchéquia', 'escudos/tchequia.webp', 'Tchéquia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#D7141A' WHERE id_time_real = 143;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 143;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(143, 'Matej Kovar', 'GOL', 76),
(143, 'Lukas Hornicek', 'GOL', 73),
(143, 'Vladimír Coufal', 'LD', 76),
(143, 'David Jurásek', 'LE', 74),
(143, 'Ladislav Krejci', 'ZAG', 79),
(143, 'Robin Hranac', 'ZAG', 75),
(143, 'David Zima', 'ZAG', 75),
(143, 'Tomáš Souček', 'VOL', 80),
(143, 'Pavel Sulc', 'MAT', 79),
(143, 'Lukas Cerv', 'MC', 75),
(143, 'Michal Sadílek', 'MC', 75),
(143, 'Patrik Schick', 'ATA', 82),
(143, 'Lukas Provod', 'PE', 76),
(143, 'Adam Hlozek', 'ATA', 75),
(143, 'Tomas Chory', 'ATA', 74),
(143, 'Mojmír Chytil', 'ATA', 74);

-- ---- Equador (Selecao, Equador) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(144, 'Equador', 'escudos/equador.webp', 'Equador', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD100' WHERE id_time_real = 144;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 144;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(144, 'Hernán Galíndez', 'GOL', 74),
(144, 'Gonzalo Valle', 'GOL', 72),
(144, 'Angelo Preciado', 'LD', 74),
(144, 'Pervis Estupiñán', 'LE', 77),
(144, 'Willian Pacho', 'ZAG', 89),
(144, 'Piero Hincapié', 'ZAG', 84),
(144, 'Joel Ordóñez', 'ZAG', 79),
(144, 'Moisés Caicedo', 'VOL', 87),
(144, 'Alan Franco', 'MC', 75),
(144, 'Pedro Vite', 'MC', 74),
(144, 'Kendry Páez', 'MAT', 74),
(144, 'Denil Castillo', 'MC', 73),
(144, 'Gonzalo Plata', 'PD', 78),
(144, 'Enner Valencia', 'ATA', 76),
(144, 'Nilson Angulo', 'PE', 75),
(144, 'Alan Minda', 'PD', 74);

-- ---- Bósnia e Herzegovina (Selecao, Bósnia e Herzegovina) -----
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(145, 'Bósnia e Herzegovina', 'escudos/bosnia_e_herzegovina.webp', 'Bósnia e Herzegovina', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#002395' WHERE id_time_real = 145;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 145;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(145, 'Nikola Vasilj', 'GOL', 75),
(145, 'Martin Zlomislic', 'GOL', 70),
(145, 'Amar Dedic', 'LD', 78),
(145, 'Tarik Muharemović', 'ZAG', 76),
(145, 'Sead Kolasinac', 'ZAG', 76),
(145, 'Nikola Katic', 'ZAG', 72),
(145, 'Stjepan Radeljic', 'ZAG', 72),
(145, 'Amir Hadziahmetovic', 'VOL', 75),
(145, 'Benjamin Tahirović', 'MC', 74),
(145, 'Ivan Šunjić', 'VOL', 72),
(145, 'Armin Gigovic', 'MC', 72),
(145, 'Amar Memić', 'MD', 72),
(145, 'Ermedin Demirovic', 'ATA', 80),
(145, 'Edin Dzeko', 'ATA', 76),
(145, 'Kerim Alajbegovic', 'PE', 75),
(145, 'Haris Tabakovic', 'ATA', 74);

-- ---- Escócia (Selecao, Escócia) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(146, 'Escócia', 'escudos/escocia.webp', 'Escócia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#1C2C5B' WHERE id_time_real = 146;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 146;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(146, 'Angus Gunn', 'GOL', 74),
(146, 'Liam Kelly', 'GOL', 72),
(146, 'Aaron Hickey', 'LD', 77),
(146, 'Andrew Robertson', 'LE', 79),
(146, 'Kieran Tierney', 'LE', 77),
(146, 'Scott McKenna', 'ZAG', 75),
(146, 'Jack Hendry', 'ZAG', 74),
(146, 'John Souttar', 'ZAG', 74),
(146, 'Scott McTominay', 'MC', 86),
(146, 'Lewis Ferguson', 'MC', 80),
(146, 'John McGinn', 'MD', 80),
(146, 'Ryan Christie', 'MC', 77),
(146, 'Ché Adams', 'ATA', 76),
(146, 'Ben Gannon-Doak', 'PD', 75),
(146, 'Lawrence Shankland', 'ATA', 74),
(146, 'George Hirst', 'ATA', 74);

-- ---- Paraguai (Selecao, Paraguai) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(147, 'Paraguai', 'escudos/paraguai.webp', 'Paraguai', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#D52B1E' WHERE id_time_real = 147;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 147;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(147, 'Orlando Gill', 'GOL', 74),
(147, 'Roberto Fernández', 'GOL', 72),
(147, 'Juan José Cáceres', 'LD', 74),
(147, 'Gustavo Gómez', 'ZAG', 80),
(147, 'Omar Alderete', 'ZAG', 77),
(147, 'Júnior Alonso', 'ZAG', 75),
(147, 'Fabián Balbuena', 'ZAG', 74),
(147, 'Diego Gómez', 'MC', 78),
(147, 'Andrés Cubas', 'VOL', 77),
(147, 'Julio Enciso', 'MAT', 77),
(147, 'Mauricio', 'MAT', 77),
(147, 'Damián Bobadilla', 'MC', 75),
(147, 'Miguel Almirón', 'PD', 77),
(147, 'Ramón Sosa', 'PE', 77),
(147, 'Antonio Sanabria', 'ATA', 74),
(147, 'Álex Arce', 'ATA', 73);

-- ---- Gana (Selecao, Gana) -------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(148, 'Gana', 'escudos/gana.webp', 'Gana', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 148;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 148;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(148, 'Lawrence Ati Zigi', 'GOL', 72),
(148, 'Benjamin Asare', 'GOL', 68),
(148, 'Marvin Senaya', 'LD', 72),
(148, 'Gideon Mensah', 'LE', 72),
(148, 'Alidu Seidu', 'ZAG', 74),
(148, 'Abdul Mumin', 'ZAG', 73),
(148, 'Jerome Opoku', 'ZAG', 72),
(148, 'Thomas Partey', 'VOL', 80),
(148, 'Elisha Owusu', 'VOL', 74),
(148, 'Augustine Boakye', 'MAT', 72),
(148, 'Caleb Yirenkyi', 'MC', 70),
(148, 'Antoine Semenyo', 'PD', 84),
(148, 'Iñaki Williams', 'ATA', 80),
(148, 'Kamaldeen Sulemana', 'PE', 77),
(148, 'Abdul Fatawu', 'PD', 76),
(148, 'Ernest Nuamah', 'PD', 76);

-- ---- República Democrática do Congo (Selecao, República Democrática do Congo) ---
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(149, 'República Democrática do Congo', 'escudos/republica_democratica_do_congo.webp', 'República Democrática do Congo', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#007FFF' WHERE id_time_real = 149;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 149;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(149, 'Matthieu Epolo', 'GOL', 72),
(149, 'Timothy Fayulu', 'GOL', 70),
(149, 'Aaron Wan-Bissaka', 'LD', 78),
(149, 'Arthur Masuaku', 'LE', 74),
(149, 'Chancel Mbemba', 'ZAG', 76),
(149, 'Axel Tuanzebe', 'ZAG', 74),
(149, 'Steve Kapuadi', 'ZAG', 72),
(149, 'Noah Sadiki', 'MC', 77),
(149, 'Ngal''ayel Mukau', 'VOL', 74),
(149, 'Charles Pickel', 'VOL', 74),
(149, 'Edo Kayembe', 'MC', 74),
(149, 'Meschack Elia', 'MAT', 72),
(149, 'Yoane Wissa', 'ATA', 80),
(149, 'Simon Banza', 'ATA', 75),
(149, 'Cédric Bakambu', 'ATA', 74),
(149, 'Théo Bongonda', 'PD', 74);

-- ---- Canadá (Selecao, Canadá) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(150, 'Canadá', 'escudos/canada.webp', 'Canadá', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#D80621' WHERE id_time_real = 150;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 150;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(150, 'Dayne St. Clair', 'GOL', 73),
(150, 'Maxime Crépeau', 'GOL', 72),
(150, 'Alistair Johnston', 'LD', 76),
(150, 'Alphonso Davies', 'LE', 82),
(150, 'Moïse Bombito', 'ZAG', 77),
(150, 'Derek Cornelius', 'ZAG', 75),
(150, 'Joel Waterman', 'ZAG', 72),
(150, 'Ismaël Koné', 'MC', 78),
(150, 'Stephen Eustaquio', 'MC', 77),
(150, 'Nathan Saliba', 'MC', 75),
(150, 'Jonathan Osorio', 'MC', 72),
(150, 'Ali Ahmed', 'ME', 73),
(150, 'Jonathan David', 'ATA', 82),
(150, 'Tajon Buchanan', 'PD', 77),
(150, 'Promise David', 'ATA', 74),
(150, 'Cyle Larin', 'ATA', 74);

-- ---- Egito (Selecao, Egito) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(151, 'Egito', 'escudos/egito.webp', 'Egito', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C8102E' WHERE id_time_real = 151;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 151;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(151, 'Mohamed El Shenawy', 'GOL', 74),
(151, 'Oufa Shobeir', 'GOL', 70),
(151, 'Mohamed Hany', 'LD', 72),
(151, 'Ahmed Fatouh', 'LE', 70),
(151, 'Mohamed Abdelmonem', 'ZAG', 74),
(151, 'Ramy Rabia', 'ZAG', 72),
(151, 'Hossam Abdelmaguid', 'ZAG', 72),
(151, 'Emam Ashour', 'MC', 76),
(151, 'Marwan Ateya', 'VOL', 73),
(151, 'Hamdy Fathy', 'VOL', 73),
(151, 'Mohanad Lasheen', 'VOL', 72),
(151, 'Mohamed Salah', 'PD', 87),
(151, 'Omar Marmoush', 'ATA', 81),
(151, 'Trezeguet', 'PE', 76),
(151, 'Zizo', 'PD', 75),
(151, 'Ibrahim Adel', 'PE', 72);

-- ---- Coreia do Sul (Selecao, Coreia do Sul) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(152, 'Coreia do Sul', 'escudos/coreia_do_sul.webp', 'Coreia do Sul', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C60C30' WHERE id_time_real = 152;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 152;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(152, 'Hyeon-woo Jo', 'GOL', 74),
(152, 'Seung-gyu Kim', 'GOL', 72),
(152, 'Young-woo Seol', 'LD', 74),
(152, 'Tae-seok Lee', 'LE', 72),
(152, 'Min-jae Kim', 'ZAG', 83),
(152, 'Han-beom Lee', 'ZAG', 73),
(152, 'Tae-hyeon Kim', 'ZAG', 70),
(152, 'Kang-in Lee', 'MAT', 80),
(152, 'In-beom Hwang', 'MC', 78),
(152, 'Jens Castrop', 'MC', 75),
(152, 'Jae-sung Lee', 'MAT', 74),
(152, 'Seung-ho Paik', 'MC', 73),
(152, 'Heung-min Son', 'PE', 82),
(152, 'Hyeon-gyu Oh', 'ATA', 75),
(152, 'Hee-chan Hwang', 'ATA', 73),
(152, 'Hyun-jun Yang', 'PD', 72);

-- ---- Uzbequistão (Selecao, Uzbequistão) -----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(153, 'Uzbequistão', 'escudos/uzbequistao.webp', 'Uzbequistão', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 153;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 153;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(153, 'Utkir Yusupov', 'GOL', 70),
(153, 'Abduvokhid Nematov', 'GOL', 69),
(153, 'Khozhiakbar Alizhonov', 'LD', 68),
(153, 'Sherzod Nasrullaev', 'LE', 68),
(153, 'Abdukodir Khusanov', 'ZAG', 81),
(153, 'Rustam Ashurmatov', 'ZAG', 70),
(153, 'Umar Eshmurodov', 'ZAG', 68),
(153, 'Otabek Shukurov', 'MC', 70),
(153, 'Aziz Ganiev', 'MC', 70),
(153, 'Odildzhon Khamrobekov', 'VOL', 68),
(153, 'Akmal Mozgovoy', 'MC', 68),
(153, 'Jamshid Iskanderov', 'MAT', 67),
(153, 'Eldor Shomurodov', 'ATA', 74),
(153, 'Abbosbek Fayzullaev', 'PE', 73),
(153, 'Oston Urunov', 'PE', 69),
(153, 'Igor Sergeev', 'ATA', 68);

-- ---- Austrália (Selecao, Austrália) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(154, 'Austrália', 'escudos/australia.webp', 'Austrália', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFCD00' WHERE id_time_real = 154;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 154;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(154, 'Mathew Ryan', 'GOL', 75),
(154, 'Paul Izzo', 'GOL', 68),
(154, 'Jacob Italiano', 'LD', 68),
(154, 'Jordan Bos', 'LE', 74),
(154, 'Harry Souttar', 'ZAG', 74),
(154, 'Alessandro Circati', 'ZAG', 74),
(154, 'Cameron Burgess', 'ZAG', 70),
(154, 'Aiden O''Neill', 'VOL', 72),
(154, 'Jackson Irvine', 'MC', 72),
(154, 'Connor Metcalfe', 'MC', 70),
(154, 'Ajdin Hrustic', 'MC', 70),
(154, 'Cammy Devlin', 'MC', 70),
(154, 'Cristian Volpato', 'PD', 73),
(154, 'Nestory Irankunda', 'PE', 72),
(154, 'Mohamed Touré', 'ATA', 70),
(154, 'Mathew Leckie', 'PE', 70);

-- ---- Cabo Verde (Selecao, Cabo Verde) -------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(155, 'Cabo Verde', 'escudos/cabo_verde.webp', 'Cabo Verde', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#003893' WHERE id_time_real = 155;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 155;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(155, 'Vozinha', 'GOL', 68),
(155, 'Márcio Rosa', 'GOL', 66),
(155, 'Wagner Pina', 'LD', 73),
(155, 'Sidny Lopes Cabral', 'LE', 70),
(155, 'Logan Costa', 'ZAG', 78),
(155, 'Roberto Lopes', 'ZAG', 68),
(155, 'Diney Borges', 'ZAG', 66),
(155, 'Kevin Pina', 'VOL', 71),
(155, 'Deroy Duarte', 'MC', 69),
(155, 'Jamiro Monteiro', 'MC', 68),
(155, 'Laros Duarte', 'VOL', 67),
(155, 'Telmo Arcanjo', 'PD', 70),
(155, 'Jovane Cabral', 'PE', 69),
(155, 'Garry Rodrigues', 'PD', 68),
(155, 'Gilson Benchimol', 'ATA', 67),
(155, 'Ryan Mendes', 'PE', 66);

-- ---- Haiti (Selecao, Haiti) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(156, 'Haiti', 'escudos/haiti.webp', 'Haiti', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#00209F' WHERE id_time_real = 156;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 156;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(156, 'Johny Placide', 'GOL', 66),
(156, 'Alexandre Pierre', 'GOL', 64),
(156, 'Jean-Kévin Duverne', 'LD', 70),
(156, 'Carlens Arcus', 'LD', 72),
(156, 'Martin Expérience', 'LE', 64),
(156, 'Hannes Delcroix', 'ZAG', 70),
(156, 'Ricardo Adé', 'ZAG', 66),
(156, 'Garven Metusala', 'ZAG', 63),
(156, 'Jean-Ricner Bellegarde', 'MC', 76),
(156, 'Danley Jean Jacques', 'VOL', 70),
(156, 'Carl Sainté', 'VOL', 62),
(156, 'Wilson Isidor', 'ATA', 76),
(156, 'Josué Casimir', 'PD', 70),
(156, 'Frantzdy Pierrot', 'ATA', 68),
(156, 'Duckens Nazon', 'ATA', 67),
(156, 'Louicius Deedson', 'PD', 67);

-- ---- Tunísia (Selecao, Tunísia) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(157, 'Tunísia', 'escudos/tunisia.webp', 'Tunísia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#E70013' WHERE id_time_real = 157;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 157;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(157, 'Aymen Dahmen', 'GOL', 70),
(157, 'Sabri Ben Hessen', 'GOL', 68),
(157, 'Yan Valery', 'LD', 72),
(157, 'Ali Abdi', 'LE', 73),
(157, 'Montassar Talbi', 'ZAG', 75),
(157, 'Dylan Bronn', 'ZAG', 70),
(157, 'Adem Arous', 'ZAG', 70),
(157, 'Ellyes Skhiri', 'VOL', 76),
(157, 'Rani Khedira', 'VOL', 76),
(157, 'Hannibal', 'MAT', 75),
(157, 'Anis Ben Slimane', 'MAT', 72),
(157, 'Mohamed Belhadj Mahmoud', 'MC', 70),
(157, 'Elias Achouri', 'PE', 72),
(157, 'Sebastian Tounekti', 'PE', 72),
(157, 'Ismaël Gharbi', 'PE', 72),
(157, 'Hazem Mastouri', 'ATA', 68);

-- ---- África do Sul (Selecao, África do Sul) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(158, 'África do Sul', 'escudos/africa_do_sul.webp', 'África do Sul', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFB81C' WHERE id_time_real = 158;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 158;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(158, 'Ronwen Williams', 'GOL', 72),
(158, 'Sipho Chaine', 'GOL', 70),
(158, 'Khuliso Mudau', 'LD', 70),
(158, 'Aubrey Modiba', 'LE', 70),
(158, 'Mbekezeli Mbokazi', 'ZAG', 70),
(158, 'Nkosinathi Sibisi', 'ZAG', 69),
(158, 'Khulumani Ndamane', 'ZAG', 68),
(158, 'Teboho Mokoena', 'VOL', 73),
(158, 'Thalente Mbatha', 'MC', 70),
(158, 'Jayden Adams', 'MC', 69),
(158, 'Yaya Sithole', 'MC', 67),
(158, 'Lyle Foster', 'ATA', 73),
(158, 'Relebohile Mofokeng', 'PE', 71),
(158, 'Oswin Appollis', 'PE', 71),
(158, 'Iqraam Rayners', 'ATA', 69),
(158, 'Themba Zwane', 'PE', 68);

-- ---- Nova Zelândia (Selecao, Nova Zelândia) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(159, 'Nova Zelândia', 'escudos/nova_zelandia.webp', 'Nova Zelândia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 159;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 159;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(159, 'Max Crocombe', 'GOL', 68),
(159, 'Alex Paulsen', 'GOL', 66),
(159, 'Tim Payne', 'LD', 64),
(159, 'Liberato Cacace', 'LE', 71),
(159, 'Tyler Bindon', 'ZAG', 69),
(159, 'Finn Surman', 'ZAG', 67),
(159, 'Michael Boxall', 'ZAG', 65),
(159, 'Joe Bell', 'VOL', 70),
(159, 'Marko Stamenić', 'VOL', 70),
(159, 'Elijah Just', 'MAT', 68),
(159, 'Callum McCowatt', 'MAT', 67),
(159, 'Ryan Thomas', 'VOL', 66),
(159, 'Chris Wood', 'ATA', 79),
(159, 'Jesse Randall', 'PD', 64),
(159, 'Ben Waine', 'ATA', 64),
(159, 'Kosta Barbarouses', 'ATA', 64);

-- ---- Panamá (Selecao, Panamá) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(160, 'Panamá', 'escudos/panama.webp', 'Panamá', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#DA121A' WHERE id_time_real = 160;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 160;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(160, 'Orlando Mosquera', 'GOL', 68),
(160, 'Luis Mejía', 'GOL', 64),
(160, 'Amir Murillo', 'LD', 73),
(160, 'Jorge Gutiérrez', 'LE', 64),
(160, 'José Córdoba', 'ZAG', 70),
(160, 'Andrés Andrade', 'ZAG', 69),
(160, 'Fidel Escobar', 'ZAG', 66),
(160, 'Adalberto Carrasquilla', 'MC', 72),
(160, 'Aníbal Godoy', 'VOL', 66),
(160, 'Cristian Martínez', 'VOL', 66),
(160, 'Carlos Harvey', 'VOL', 65),
(160, 'José Luis Rodríguez', 'PE', 69),
(160, 'Ismael Díaz', 'PE', 68),
(160, 'Yoel Bárcenas', 'PD', 66),
(160, 'José Fajardo', 'ATA', 65),
(160, 'Cecilio Waterman', 'ATA', 64);

-- ---- Irã (Selecao, Irã) ---------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(161, 'Irã', 'escudos/ira.webp', 'Irã', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#F2F2F2' WHERE id_time_real = 161;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 161;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(161, 'Alireza Beiranvand', 'GOL', 70),
(161, 'Payam Niazmand', 'GOL', 68),
(161, 'Ramin Rezaeian', 'LD', 66),
(161, 'Arya Yousefi', 'LD', 68),
(161, 'Milad Mohammadi', 'LE', 68),
(161, 'Hossein Kanaani', 'ZAG', 70),
(161, 'Shoja Khalilzadeh', 'ZAG', 66),
(161, 'Saeed Ezatolahi', 'VOL', 71),
(161, 'Saman Ghoddos', 'MAT', 70),
(161, 'Amirhossein Hosseinzadeh', 'MAT', 70),
(161, 'Mohammad Ghorbani', 'VOL', 68),
(161, 'Mehdi Taremi', 'ATA', 77),
(161, 'Mehdi Ghayedi', 'PE', 72),
(161, 'Alireza Jahanbakhsh', 'PD', 70),
(161, 'Mohammad Mohebi', 'PE', 70),
(161, 'Ali Alipour', 'ATA', 69);

-- ---- Curaçao (Selecao, Curaçao) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(162, 'Curaçao', 'escudos/curacao.webp', 'Curaçao', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#002B7F' WHERE id_time_real = 162;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 162;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(162, 'Eloy Room', 'GOL', 66),
(162, 'Trevor Doornbusch', 'GOL', 60),
(162, 'Shurandy Sambo', 'LD', 67),
(162, 'Sherel Floranus', 'LE', 66),
(162, 'Armando Obispo', 'ZAG', 71),
(162, 'Riechedly Bazoer', 'ZAG', 69),
(162, 'Deveron Fonville', 'ZAG', 66),
(162, 'Juninho Bacuna', 'MC', 70),
(162, 'Tahith Chong', 'MAT', 71),
(162, 'Leandro Bacuna', 'MC', 66),
(162, 'Kevin Felida', 'VOL', 64),
(162, 'Sontje Hansen', 'PD', 71),
(162, 'Jeremy Antonisse', 'PE', 66),
(162, 'Jürgen Locadia', 'ATA', 65),
(162, 'Jearl Margaritha', 'PE', 65),
(162, 'Brandley Kuwas', 'PD', 64);

-- ---- Jordânia (Selecao, Jordânia) -----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(163, 'Jordânia', 'escudos/jordania.webp', 'Jordânia', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 163;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 163;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(163, 'Yazeed Abulaila', 'GOL', 68),
(163, 'Abdallah Al-Fakhouri', 'GOL', 64),
(163, 'Ehsan Haddad', 'LD', 64),
(163, 'Mohannad Abu Taha', 'LE', 64),
(163, 'Yazan Al-Arab', 'ZAG', 68),
(163, 'Abdallah Nasib', 'ZAG', 66),
(163, 'Saed Al-Rousan', 'ZAG', 65),
(163, 'Nizar Al-Rashdan', 'VOL', 67),
(163, 'Noor Al-Rawabdeh', 'MC', 66),
(163, 'Amer Jamous', 'MC', 65),
(163, 'Ibrahim Saadeh', 'MC', 64),
(163, 'Mousa Al-Tamari', 'PD', 77),
(163, 'Ali Olwan', 'ATA', 68),
(163, 'Mohammad Abu Zrayq', 'PD', 66),
(163, 'Mahmoud Al-Mardi', 'PE', 64),
(163, 'Odeh Fakhoury', 'PE', 63);

-- ---- Arábia Saudita (Selecao, Arábia Saudita) -----------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(164, 'Arábia Saudita', 'escudos/arabia_saudita.webp', 'Arábia Saudita', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#006C35' WHERE id_time_real = 164;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 164;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(164, 'Nawaf Al-Aqidi', 'GOL', 70),
(164, 'Mohammed Al-Owais', 'GOL', 68),
(164, 'Saud Abdulhamid', 'LD', 76),
(164, 'Ali Majrashi', 'LD', 68),
(164, 'Moteb Al-Harbi', 'LE', 69),
(164, 'Hassan Tambakti', 'ZAG', 70),
(164, 'Abdulelah Al-Amri', 'ZAG', 69),
(164, 'Ali Lajami', 'ZAG', 67),
(164, 'Musab Al-Juwayr', 'MC', 73),
(164, 'Mohamed Kanno', 'MC', 70),
(164, 'Nasser Al-Dawsari', 'MC', 69),
(164, 'Abdullah Al-Khaibari', 'VOL', 67),
(164, 'Salem Al-Dawsari', 'PE', 75),
(164, 'Feras Al-Buraikan', 'ATA', 72),
(164, 'Saleh Al-Shehri', 'ATA', 69),
(164, 'Sultan Mandash', 'PD', 66);

-- ---- Catar (Selecao, Catar) -----------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(165, 'Catar', 'escudos/catar.webp', 'Catar', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#8A1538' WHERE id_time_real = 165;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 165;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(165, 'Meshaal Barsham', 'GOL', 68),
(165, 'Mahmoud Abunada', 'GOL', 64),
(165, 'Pedro Miguel', 'LD', 64),
(165, 'Homam Al-Amin', 'LE', 64),
(165, 'Boualem Khoukhi', 'ZAG', 66),
(165, 'Lucas Mendes', 'ZAG', 65),
(165, 'Issa Laye', 'ZAG', 63),
(165, 'Assim Madibo', 'VOL', 66),
(165, 'Karim Boudiaf', 'VOL', 65),
(165, 'Abdulaziz Hatim', 'MC', 65),
(165, 'Ahmed Fathi', 'VOL', 63),
(165, 'Akram Afif', 'PE', 77),
(165, 'Almoez Ali', 'ATA', 72),
(165, 'Edmílson Junior', 'PE', 69),
(165, 'Hassan Al-Haydos', 'PD', 68),
(165, 'Ahmed Alaaeldin', 'ATA', 65);

-- ---- Iraque (Selecao, Iraque) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(166, 'Iraque', 'escudos/iraque.webp', 'Iraque', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#007A3D' WHERE id_time_real = 166;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Seleções') WHERE id_time_real = 166;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(166, 'Ahmed Basil Fadhil', 'GOL', 66),
(166, 'Jalal Hassan', 'GOL', 64),
(166, 'Hussein Ali', 'LD', 65),
(166, 'Merchas Doski', 'LE', 68),
(166, 'Akam Hashem', 'ZAG', 66),
(166, 'Zaid Tahseen', 'ZAG', 66),
(166, 'Frans Putros', 'ZAG', 64),
(166, 'Amir Al-Ammari', 'VOL', 68),
(166, 'Aimar Sher', 'MC', 68),
(166, 'Zidane Iqbal', 'MC', 68),
(166, 'Kevin Yakob', 'MC', 66),
(166, 'Ali Al-Hamadi', 'ATA', 70),
(166, 'Mohanad Ali', 'ATA', 69),
(166, 'Aymen Hussein', 'ATA', 68),
(166, 'Marko Farji', 'PE', 67),
(166, 'Ibrahim Bayesh', 'PD', 66);

-- ---- Barcelona 2012 (Clube, Espanha) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(167, 'Barcelona 2012', 'escudos/barcelona_2012.webp', 'Espanha', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#A50044' WHERE id_time_real = 167;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Times Especiais') WHERE id_time_real = 167;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(167, 'Víctor Valdés', 'GOL', 87),
(167, 'José Manuel Pinto', 'GOL', 78),
(167, 'Daniel Alves', 'LD', 88),
(167, 'Éric Abidal', 'LE', 84),
(167, 'Gerard Piqué', 'ZAG', 88),
(167, 'Carles Puyol', 'ZAG', 88),
(167, 'Javier Mascherano', 'ZAG', 86),
(167, 'Sergio Busquets', 'VOL', 88),
(167, 'Xavi', 'MC', 92),
(167, 'Andrés Iniesta', 'MC', 92),
(167, 'Cesc Fàbregas', 'MAT', 87),
(167, 'Seydou Keita', 'VOL', 82),
(167, 'Lionel Messi', 'ATA', 97),
(167, 'David Villa', 'ATA', 87),
(167, 'Alexis Sánchez', 'PE', 85),
(167, 'Pedro', 'PD', 84);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 167 AND nome = 'Daniel Alves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 167 AND nome = 'Daniel Alves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 167 AND nome = 'Éric Abidal';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 167 AND nome = 'Carles Puyol';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 167 AND nome = 'Javier Mascherano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 167 AND nome = 'Sergio Busquets';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 167 AND nome = 'Sergio Busquets';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 167 AND nome = 'Xavi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 167 AND nome = 'Andrés Iniesta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 167 AND nome = 'Andrés Iniesta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 167 AND nome = 'Cesc Fàbregas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 167 AND nome = 'Cesc Fàbregas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 167 AND nome = 'Seydou Keita';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 167 AND nome = 'Lionel Messi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 167 AND nome = 'Lionel Messi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 167 AND nome = 'David Villa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 167 AND nome = 'Alexis Sánchez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 167 AND nome = 'Alexis Sánchez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 167 AND nome = 'Pedro';

-- ---- Manchester United 2008 (Clube, Inglaterra) ---------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(168, 'Manchester United 2008', 'escudos/manchester_united.webp', 'Inglaterra', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#DA291C' WHERE id_time_real = 168;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Times Especiais') WHERE id_time_real = 168;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(168, 'Edwin van der Sar', 'GOL', 89),
(168, 'Tomasz Kuszczak', 'GOL', 75),
(168, 'Wes Brown', 'LD', 82),
(168, 'Patrice Evra', 'LE', 87),
(168, 'Rio Ferdinand', 'ZAG', 89),
(168, 'Nemanja Vidić', 'ZAG', 89),
(168, 'John O''Shea', 'ZAG', 79),
(168, 'Paul Scholes', 'MC', 88),
(168, 'Michael Carrick', 'VOL', 86),
(168, 'Owen Hargreaves', 'VOL', 84),
(168, 'Anderson', 'MC', 81),
(168, 'Ryan Giggs', 'ME', 86),
(168, 'Cristiano Ronaldo', 'PD', 96),
(168, 'Wayne Rooney', 'ATA', 89),
(168, 'Carlos Tevez', 'ATA', 87),
(168, 'Nani', 'PE', 82);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 168 AND nome = 'Wes Brown';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 168 AND nome = 'John O''Shea';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 168 AND nome = 'John O''Shea';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 168 AND nome = 'Paul Scholes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 168 AND nome = 'Michael Carrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 168 AND nome = 'Owen Hargreaves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 168 AND nome = 'Anderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 168 AND nome = 'Anderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 168 AND nome = 'Ryan Giggs';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 168 AND nome = 'Ryan Giggs';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 168 AND nome = 'Cristiano Ronaldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 168 AND nome = 'Cristiano Ronaldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 168 AND nome = 'Wayne Rooney';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 168 AND nome = 'Wayne Rooney';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 168 AND nome = 'Carlos Tevez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 168 AND nome = 'Carlos Tevez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 168 AND nome = 'Nani';

-- ---- Brasil 1970 (Selecao, Brasil) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(169, 'Brasil 1970', 'escudos/brasil.webp', 'Brasil', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#FFDC02' WHERE id_time_real = 169;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Times Especiais') WHERE id_time_real = 169;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(169, 'Félix', 'GOL', 80),
(169, 'Leão', 'GOL', 78),
(169, 'Carlos Alberto Torres', 'LD', 91),
(169, 'Everaldo', 'LE', 82),
(169, 'Brito', 'ZAG', 84),
(169, 'Piazza', 'ZAG', 85),
(169, 'Fontana', 'ZAG', 77),
(169, 'Clodoaldo', 'VOL', 87),
(169, 'Gérson', 'MC', 91),
(169, 'Rivelino', 'ME', 92),
(169, 'Paulo César Caju', 'PE', 84),
(169, 'Pelé', 'MAT', 99),
(169, 'Jairzinho', 'PD', 93),
(169, 'Tostão', 'ATA', 92),
(169, 'Edu', 'PE', 80),
(169, 'Roberto Miranda', 'ATA', 78);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 169 AND nome = 'Carlos Alberto Torres';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 169 AND nome = 'Piazza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 169 AND nome = 'Clodoaldo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 169 AND nome = 'Gérson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 169 AND nome = 'Rivelino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 169 AND nome = 'Rivelino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 169 AND nome = 'Paulo César Caju';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 169 AND nome = 'Paulo César Caju';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 169 AND nome = 'Pelé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 169 AND nome = 'Pelé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 169 AND nome = 'Jairzinho';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 169 AND nome = 'Tostão';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 169 AND nome = 'Edu';

-- ---- Boca Juniors (Clube, Argentina) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(170, 'Boca Juniors', 'escudos/boca_juniors.webp', 'Argentina', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#103F79' WHERE id_time_real = 170;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 170;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(170, 'Álvaro Montero', 'GOL', 74),
(170, 'Leandro Brey', 'GOL', 72),
(170, 'Lautaro Di Lollo', 'ZAG', 77),
(170, 'Ayrton Costa', 'ZAG', 76),
(170, 'Facundo Herrera', 'ZAG', 76),
(170, 'Marco Pellegrino', 'ZAG', 74),
(170, 'Leandro Lozano', 'LD', 75),
(170, 'Lautaro Blanco', 'LE', 75),
(170, 'Milton Delgado', 'VOL', 78),
(170, 'Santiago Ascacíbar', 'VOL', 76),
(170, 'Leandro Paredes', 'VOL', 79),
(170, 'Tomás Aranda', 'MAT', 78),
(170, 'Sebastián Villa', 'PE', 76),
(170, 'Leonel Flores', 'PD', 77),
(170, 'Miguel Merentiel', 'ATA', 75),
(170, 'Adam Bareiro', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 170 AND nome = 'Leandro Lozano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 170 AND nome = 'Lautaro Blanco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 170 AND nome = 'Milton Delgado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 170 AND nome = 'Santiago Ascacíbar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 170 AND nome = 'Leandro Paredes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 170 AND nome = 'Tomás Aranda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 170 AND nome = 'Sebastián Villa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 170 AND nome = 'Sebastián Villa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 170 AND nome = 'Leonel Flores';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 170 AND nome = 'Leonel Flores';

-- ---- Estudiantes (Clube, Argentina) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(171, 'Estudiantes', 'escudos/estudiantes.webp', 'Argentina', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#E30613' WHERE id_time_real = 171;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 171;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(171, 'Fernando Muslera', 'GOL', 74),
(171, 'Fabricio Iacovich', 'GOL', 69),
(171, 'Tomás Palacios', 'ZAG', 77),
(171, 'Santiago Núñez', 'ZAG', 73),
(171, 'Leandro González Pírez', 'ZAG', 70),
(171, 'Eros Mancuso', 'LD', 73),
(171, 'Santiago Arzamendia', 'LE', 73),
(171, 'Jalil Elías', 'VOL', 72),
(171, 'Gabriel Neves', 'VOL', 71),
(171, 'Alexis Castro', 'MC', 71),
(171, 'Baltasar Rodríguez', 'MAT', 75),
(171, 'Miguel Monsalve', 'MAT', 74),
(171, 'Joaquín Tobio Burgos', 'PE', 74),
(171, 'Tiago Palacios', 'PD', 75),
(171, 'Joaquín Correa', 'ATA', 73),
(171, 'Adolfo Gaich', 'ATA', 71);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 171 AND nome = 'Eros Mancuso';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 171 AND nome = 'Santiago Arzamendia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 171 AND nome = 'Jalil Elías';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 171 AND nome = 'Gabriel Neves';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 171 AND nome = 'Alexis Castro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 171 AND nome = 'Alexis Castro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 171 AND nome = 'Baltasar Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 171 AND nome = 'Miguel Monsalve';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 171 AND nome = 'Joaquín Tobio Burgos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 171 AND nome = 'Joaquín Tobio Burgos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 171 AND nome = 'Tiago Palacios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 171 AND nome = 'Tiago Palacios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 171 AND nome = 'Joaquín Correa';

-- ---- Rosario Central (Clube, Argentina) -----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(172, 'Rosario Central', 'escudos/rosario_central.webp', 'Argentina', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0D3B8C' WHERE id_time_real = 172;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 172;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(172, 'Conan Ledesma', 'GOL', 72),
(172, 'Axel Werner', 'GOL', 69),
(172, 'Ignacio Ovando', 'ZAG', 77),
(172, 'Gastón Ávila', 'ZAG', 74),
(172, 'Juan Giménez', 'ZAG', 73),
(172, 'Emanuel Coronel', 'LD', 73),
(172, 'Agustín Sández', 'LE', 73),
(172, 'Franco Ibarra', 'VOL', 76),
(172, 'Vicente Pizarro', 'VOL', 75),
(172, 'Alan Rodríguez', 'MC', 73),
(172, 'Jáminton Campaz', 'PE', 76),
(172, 'Giovanni Cantizano', 'PE', 74),
(172, 'Julián Fernández', 'PD', 74),
(172, 'Ángel Di María', 'PD', 79),
(172, 'Tomás Badaloni', 'ATA', 75),
(172, 'Enzo Copetti', 'ATA', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 172 AND nome = 'Emanuel Coronel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 172 AND nome = 'Agustín Sández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 172 AND nome = 'Franco Ibarra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 172 AND nome = 'Vicente Pizarro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 172 AND nome = 'Alan Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 172 AND nome = 'Alan Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 172 AND nome = 'Jáminton Campaz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 172 AND nome = 'Jáminton Campaz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 172 AND nome = 'Giovanni Cantizano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 172 AND nome = 'Giovanni Cantizano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 172 AND nome = 'Julián Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 172 AND nome = 'Julián Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 172 AND nome = 'Ángel Di María';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 172 AND nome = 'Ángel Di María';

-- ---- Independiente Rivadavia (Clube, Argentina) ---------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(173, 'Independiente Rivadavia', 'escudos/independiente_rivadavia.webp', 'Argentina', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#1F2A6B' WHERE id_time_real = 173;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 173;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(173, 'Nicolás Bolcato', 'GOL', 74),
(173, 'Ramiro Macagno', 'GOL', 69),
(173, 'Sheyko Studer', 'ZAG', 76),
(173, 'Alejo Osella', 'ZAG', 71),
(173, 'Leonard Costa', 'ZAG', 71),
(173, 'Luciano Gómez', 'LD', 70),
(173, 'Juan Elordi', 'LE', 69),
(173, 'Leonel Bucca', 'VOL', 70),
(173, 'Stefano Moreyra', 'VOL', 70),
(173, 'José Florentín', 'MC', 73),
(173, 'Matías Fernández', 'MAT', 76),
(173, 'Diego Crego', 'PE', 68),
(173, 'Rodrigo Atencio', 'PD', 73),
(173, 'Maximiliano Salas', 'ATA', 75),
(173, 'Álex Arce', 'ATA', 73),
(173, 'Fabrizio Sartori', 'ATA', 74);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 173 AND nome = 'Luciano Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 173 AND nome = 'Juan Elordi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 173 AND nome = 'Leonel Bucca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 173 AND nome = 'Stefano Moreyra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 173 AND nome = 'José Florentín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 173 AND nome = 'José Florentín';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 173 AND nome = 'Matías Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 173 AND nome = 'Diego Crego';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 173 AND nome = 'Diego Crego';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 173 AND nome = 'Rodrigo Atencio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 173 AND nome = 'Rodrigo Atencio';

-- ---- Lanús (Clube, Argentina) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(174, 'Lanús', 'escudos/lanus.webp', 'Argentina', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#7A1E2C' WHERE id_time_real = 174;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 174;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(174, 'Nahuel Losada', 'GOL', 74),
(174, 'Franco Petroli', 'GOL', 72),
(174, 'José Canale', 'ZAG', 73),
(174, 'Ronaldo Dejesús', 'ZAG', 71),
(174, 'Gonzalo Pérez', 'ZAG', 71),
(174, 'Tomás Guidara', 'LD', 71),
(174, 'Sasha Marcich', 'LE', 74),
(174, 'Agustín Medina', 'VOL', 75),
(174, 'Agustín Cardozo', 'VOL', 73),
(174, 'Felipe Peña Biafore', 'VOL', 73),
(174, 'Marcelino Moreno', 'MAT', 75),
(174, 'Matías Sepúlveda', 'ME', 71),
(174, 'Ramiro Carrera', 'MD', 71),
(174, 'Eduardo Salvio', 'PD', 72),
(174, 'Yoshan Valois', 'ATA', 74),
(174, 'Allan Wlk', 'ATA', 73);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 174 AND nome = 'Tomás Guidara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 174 AND nome = 'Sasha Marcich';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 174 AND nome = 'Agustín Medina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 174 AND nome = 'Agustín Cardozo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 174 AND nome = 'Felipe Peña Biafore';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 174 AND nome = 'Marcelino Moreno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 174 AND nome = 'Matías Sepúlveda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 174 AND nome = 'Matías Sepúlveda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 174 AND nome = 'Ramiro Carrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 174 AND nome = 'Ramiro Carrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 174 AND nome = 'Eduardo Salvio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 174 AND nome = 'Eduardo Salvio';

-- ---- Platense (Clube, Argentina) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(175, 'Platense', 'escudos/platense.webp', 'Argentina', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 175;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 175;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(175, 'Juan Pablo Cozzani', 'GOL', 74),
(175, 'Nicolás Sumavil', 'GOL', 69),
(175, 'Ignacio Vázquez', 'ZAG', 73),
(175, 'Eugenio Raggio', 'ZAG', 71),
(175, 'Santiago Quirós', 'ZAG', 70),
(175, 'Juan Ignacio Saborido', 'LD', 72),
(175, 'Tomás Silva', 'LE', 73),
(175, 'Maximiliano Amarfil', 'VOL', 73),
(175, 'Iván Gómez', 'VOL', 71),
(175, 'Pablo Ferreira', 'MC', 73),
(175, 'Franco Zapiola', 'MAT', 73),
(175, 'Gastón Togni', 'PE', 72),
(175, 'Guido Mainero', 'PD', 73),
(175, 'Nicolás Retamar', 'PD', 71),
(175, 'Tomás Nasif', 'ATA', 71),
(175, 'Nicolás López', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 175 AND nome = 'Juan Ignacio Saborido';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 175 AND nome = 'Tomás Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 175 AND nome = 'Maximiliano Amarfil';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 175 AND nome = 'Iván Gómez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 175 AND nome = 'Pablo Ferreira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 175 AND nome = 'Pablo Ferreira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 175 AND nome = 'Franco Zapiola';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 175 AND nome = 'Gastón Togni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 175 AND nome = 'Gastón Togni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 175 AND nome = 'Guido Mainero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 175 AND nome = 'Guido Mainero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 175 AND nome = 'Nicolás Retamar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 175 AND nome = 'Nicolás Retamar';

-- ---- Independiente del Valle (Clube, Equador) -----------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(176, 'Independiente del Valle', 'escudos/independiente_del_valle.webp', 'Equador', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#0B1F4D' WHERE id_time_real = 176;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 176;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(176, 'Aldair Quintana', 'GOL', 71),
(176, 'Guido Villar', 'GOL', 71),
(176, 'Mateo Carabajal', 'ZAG', 70),
(176, 'Juan Viacava', 'ZAG', 69),
(176, 'Andy Velasco', 'ZAG', 69),
(176, 'Daykol Romero', 'LD', 72),
(176, 'Layan Loor', 'LE', 72),
(176, 'Jordy Alcívar', 'VOL', 73),
(176, 'Jhegson Méndez', 'VOL', 70),
(176, 'Hugo Quintana', 'MC', 73),
(176, 'Patrik Mercado', 'MAT', 76),
(176, 'Emerson Pata', 'PE', 74),
(176, 'Edwin Quintero', 'PD', 74),
(176, 'Matías Perelló', 'PD', 73),
(176, 'Djorkaeff Reasco', 'ATA', 71),
(176, 'Carlos González', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 176 AND nome = 'Daykol Romero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 176 AND nome = 'Layan Loor';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 176 AND nome = 'Jordy Alcívar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 176 AND nome = 'Jhegson Méndez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 176 AND nome = 'Hugo Quintana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 176 AND nome = 'Hugo Quintana';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 176 AND nome = 'Patrik Mercado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 176 AND nome = 'Emerson Pata';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 176 AND nome = 'Emerson Pata';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 176 AND nome = 'Edwin Quintero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 176 AND nome = 'Edwin Quintero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 176 AND nome = 'Matías Perelló';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 176 AND nome = 'Matías Perelló';

-- ---- Peñarol (Clube, Uruguai) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(177, 'Peñarol', 'escudos/penarol.webp', 'Uruguai', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD100' WHERE id_time_real = 177;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 177;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(177, 'Washington Aguerre', 'GOL', 69),
(177, 'Sebastián Britos', 'GOL', 66),
(177, 'Nahuel Herrera', 'ZAG', 74),
(177, 'Lucas Ferreira', 'ZAG', 72),
(177, 'Mauricio Lemos', 'ZAG', 69),
(177, 'Brian Barboza', 'LD', 68),
(177, 'Thiago Espinosa', 'LE', 72),
(177, 'Eric Remedi', 'VOL', 71),
(177, 'Jesús Trindade', 'VOL', 69),
(177, 'Nicolás Fernández', 'MC', 73),
(177, 'Leonardo Fernández', 'MAT', 75),
(177, 'Leonel Jaime', 'PE', 74),
(177, 'Luis Angulo', 'PE', 72),
(177, 'Stiven Muhlethaler', 'MD', 68),
(177, 'Matías Arezo', 'ATA', 75),
(177, 'Facundo Batista', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 177 AND nome = 'Brian Barboza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 177 AND nome = 'Thiago Espinosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 177 AND nome = 'Eric Remedi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 177 AND nome = 'Jesús Trindade';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 177 AND nome = 'Nicolás Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 177 AND nome = 'Nicolás Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 177 AND nome = 'Leonardo Fernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 177 AND nome = 'Leonel Jaime';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 177 AND nome = 'Leonel Jaime';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 177 AND nome = 'Luis Angulo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 177 AND nome = 'Luis Angulo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 177 AND nome = 'Stiven Muhlethaler';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 177 AND nome = 'Stiven Muhlethaler';

-- ---- Cerro Porteño (Clube, Paraguai) --------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(178, 'Cerro Porteño', 'escudos/cerro_porteno.webp', 'Paraguai', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C8102E' WHERE id_time_real = 178;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 178;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(178, 'Manuel Roffo', 'GOL', 73),
(178, 'Ángel Martínez', 'GOL', 68),
(178, 'Lucas Quintana', 'ZAG', 75),
(178, 'Lucas Merolla', 'ZAG', 71),
(178, 'Alexis Cañete', 'ZAG', 70),
(178, 'Fabricio Domínguez', 'LD', 71),
(178, 'Blas Riveros', 'LE', 71),
(178, 'Jorge Morel', 'VOL', 71),
(178, 'Piris da Motta', 'VOL', 70),
(178, 'Agustín Almendra', 'MC', 73),
(178, 'Cristhian Paredes', 'MC', 71),
(178, 'Mateo Klimowicz', 'MAT', 72),
(178, 'Ignacio Aliseda', 'PE', 72),
(178, 'Gabriel Aguayo', 'PD', 72),
(178, 'Jonatan Torres', 'ATA', 70),
(178, 'Juan Iturbe', 'ATA', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 178 AND nome = 'Fabricio Domínguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 178 AND nome = 'Blas Riveros';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 178 AND nome = 'Jorge Morel';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 178 AND nome = 'Piris da Motta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 178 AND nome = 'Agustín Almendra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 178 AND nome = 'Agustín Almendra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 178 AND nome = 'Cristhian Paredes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 178 AND nome = 'Cristhian Paredes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 178 AND nome = 'Mateo Klimowicz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 178 AND nome = 'Ignacio Aliseda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 178 AND nome = 'Ignacio Aliseda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 178 AND nome = 'Gabriel Aguayo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 178 AND nome = 'Gabriel Aguayo';

-- ---- Libertad (Clube, Paraguai) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(179, 'Libertad', 'escudos/libertad.webp', 'Paraguai', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#1A1A1A' WHERE id_time_real = 179;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 179;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(179, 'Rodrigo Morínigo', 'GOL', 70),
(179, 'Ángel González', 'GOL', 68),
(179, 'Robert Rojas', 'ZAG', 71),
(179, 'Gilberto Flores', 'ZAG', 71),
(179, 'Thiago Fernández', 'ZAG', 69),
(179, 'Estiven Villalba', 'LD', 70),
(179, 'Néstor Giménez', 'LE', 71),
(179, 'Álvaro Campuzano', 'VOL', 70),
(179, 'Hernesto Caballero', 'VOL', 68),
(179, 'Agustín Manzur', 'MC', 73),
(179, 'Lucas Sanabria', 'MC', 70),
(179, 'Elvio Vera', 'PE', 70),
(179, 'Rodrigo Villalba', 'PD', 72),
(179, 'Iván Franco', 'PD', 71),
(179, 'Iván Ramírez', 'ATA', 71),
(179, 'Gustavo Aguilar', 'ATA', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 179 AND nome = 'Estiven Villalba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 179 AND nome = 'Néstor Giménez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 179 AND nome = 'Álvaro Campuzano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 179 AND nome = 'Hernesto Caballero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 179 AND nome = 'Agustín Manzur';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 179 AND nome = 'Agustín Manzur';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 179 AND nome = 'Lucas Sanabria';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 179 AND nome = 'Lucas Sanabria';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 179 AND nome = 'Elvio Vera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 179 AND nome = 'Elvio Vera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 179 AND nome = 'Rodrigo Villalba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 179 AND nome = 'Rodrigo Villalba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 179 AND nome = 'Iván Franco';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 179 AND nome = 'Iván Franco';

-- ---- LDU Quito (Clube, Equador) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(180, 'LDU Quito', 'escudos/ldu_quito.webp', 'Equador', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 180;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 180;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(180, 'Gonzalo Valle', 'GOL', 72),
(180, 'Alexis Villa', 'GOL', 67),
(180, 'Luis Segovia', 'ZAG', 71),
(180, 'Richard Mina', 'ZAG', 70),
(180, 'Gian Franco Allala', 'ZAG', 69),
(180, 'Marcelo Weigandt', 'LD', 72),
(180, 'José Carabalí', 'LE', 70),
(180, 'Juanse Rodríguez', 'VOL', 71),
(180, 'Iván Zambrano', 'VOL', 70),
(180, 'Gabriel Villamíl', 'MC', 71),
(180, 'Cristian Tobar', 'MC', 71),
(180, 'Lucas Rodríguez', 'MAT', 73),
(180, 'Alexander Alvarado', 'PE', 71),
(180, 'Janner Corozo', 'PD', 70),
(180, 'Michael Estrada', 'ATA', 70),
(180, 'Deyverson', 'ATA', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 180 AND nome = 'Marcelo Weigandt';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 180 AND nome = 'José Carabalí';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 180 AND nome = 'Juanse Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 180 AND nome = 'Iván Zambrano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 180 AND nome = 'Gabriel Villamíl';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 180 AND nome = 'Gabriel Villamíl';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 180 AND nome = 'Cristian Tobar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 180 AND nome = 'Cristian Tobar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 180 AND nome = 'Lucas Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 180 AND nome = 'Alexander Alvarado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 180 AND nome = 'Alexander Alvarado';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 180 AND nome = 'Janner Corozo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 180 AND nome = 'Janner Corozo';

-- ---- Nacional (Clube, Uruguai) --------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(181, 'Nacional', 'escudos/nacional_uruguai.webp', 'Uruguai', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 181;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 181;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(181, 'Ignacio Suárez', 'GOL', 68),
(181, 'Luis Mejía', 'GOL', 64),
(181, 'Francisco Calvo', 'ZAG', 69),
(181, 'Tomás Viera', 'ZAG', 68),
(181, 'Agustín Rogel', 'ZAG', 68),
(181, 'Gastón Martirena', 'LD', 75),
(181, 'Emiliano Ancheta', 'LD', 71),
(181, 'Benjamín Núñez', 'LE', 68),
(181, 'Bruno Zuculini', 'VOL', 69),
(181, 'Juan Ignacio García', 'VOL', 67),
(181, 'Luciano Boggio', 'MC', 71),
(181, 'Santiago Silva', 'MC', 70),
(181, 'Alejandro Martínez', 'PE', 69),
(181, 'Tomás Verón Lupi', 'PD', 70),
(181, 'Maxi Gómez', 'ATA', 73),
(181, 'Maximiliano Silvera', 'ATA', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 181 AND nome = 'Gastón Martirena';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 181 AND nome = 'Emiliano Ancheta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 181 AND nome = 'Benjamín Núñez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 181 AND nome = 'Bruno Zuculini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 181 AND nome = 'Juan Ignacio García';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 181 AND nome = 'Luciano Boggio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 181 AND nome = 'Luciano Boggio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 181 AND nome = 'Santiago Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 181 AND nome = 'Santiago Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 181 AND nome = 'Alejandro Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 181 AND nome = 'Alejandro Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 181 AND nome = 'Tomás Verón Lupi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 181 AND nome = 'Tomás Verón Lupi';

-- ---- Universidad Católica (Clube, Chile) ----------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(182, 'Universidad Católica', 'escudos/universidad_catolica.webp', 'Chile', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F2F2F2' WHERE id_time_real = 182;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 182;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(182, 'Vicente Bernedo', 'GOL', 70),
(182, 'Darío Melo', 'GOL', 67),
(182, 'Daniel González', 'ZAG', 72),
(182, 'Juan Ignacio Díaz', 'ZAG', 70),
(182, 'Branco Ampuero', 'ZAG', 69),
(182, 'Sebastián Arancibia', 'LD', 71),
(182, 'Nicolás L''Huillier', 'LE', 68),
(182, 'Jhojan Valencia', 'VOL', 71),
(182, 'Alfred Canales', 'VOL', 70),
(182, 'Jimmy Martínez', 'MC', 71),
(182, 'Matías Palavecino', 'MAT', 71),
(182, 'Justo Giani', 'PE', 74),
(182, 'Clemente Montes', 'PE', 72),
(182, 'Cristian Cuevas', 'PE', 70),
(182, 'Diego Valencia', 'ATA', 69),
(182, 'Juan Francisco Rossel', 'ATA', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 182 AND nome = 'Sebastián Arancibia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 182 AND nome = 'Nicolás L''Huillier';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 182 AND nome = 'Jhojan Valencia';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 182 AND nome = 'Alfred Canales';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 182 AND nome = 'Jimmy Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 182 AND nome = 'Jimmy Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 182 AND nome = 'Matías Palavecino';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 182 AND nome = 'Justo Giani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 182 AND nome = 'Justo Giani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 182 AND nome = 'Clemente Montes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 182 AND nome = 'Clemente Montes';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 182 AND nome = 'Cristian Cuevas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 182 AND nome = 'Cristian Cuevas';

-- ---- Barcelona de Guayaquil (Clube, Equador) ------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(183, 'Barcelona de Guayaquil', 'escudos/barcelona_guayaquil.webp', 'Equador', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#FFD100' WHERE id_time_real = 183;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 183;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(183, 'José Contreras', 'GOL', 71),
(183, 'José Angulo', 'GOL', 68),
(183, 'Álex Rangel', 'ZAG', 72),
(183, 'Gustavo Vallecilla', 'ZAG', 71),
(183, 'Javier Báez', 'ZAG', 68),
(183, 'Bryan Carabalí', 'LD', 70),
(183, 'Jonathan Perlaza', 'LE', 70),
(183, 'Jefferson Intriago', 'VOL', 71),
(183, 'Matías Lugo', 'VOL', 70),
(183, 'Jhonny Quiñónez', 'VOL', 70),
(183, 'Tomás Martínez', 'MAT', 69),
(183, 'Luis Cano', 'PE', 70),
(183, 'Jefferson Wila', 'PE', 70),
(183, 'Héctor Villalba', 'PD', 70),
(183, 'Tomás Rodríguez', 'ATA', 71),
(183, 'Sergio Díaz', 'ATA', 68);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 183 AND nome = 'Bryan Carabalí';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 183 AND nome = 'Jonathan Perlaza';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 183 AND nome = 'Jefferson Intriago';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 183 AND nome = 'Matías Lugo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 183 AND nome = 'Jhonny Quiñónez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 183 AND nome = 'Tomás Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 183 AND nome = 'Luis Cano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 183 AND nome = 'Luis Cano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 183 AND nome = 'Jefferson Wila';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 183 AND nome = 'Jefferson Wila';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 183 AND nome = 'Héctor Villalba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 183 AND nome = 'Héctor Villalba';

-- ---- Junior Barranquilla (Clube, Colômbia) --------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(184, 'Junior Barranquilla', 'escudos/junior_barranquilla.webp', 'Colômbia', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#C8102E' WHERE id_time_real = 184;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 184;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(184, 'Mauro Silveira', 'GOL', 71),
(184, 'Jefersson Martínez', 'GOL', 68),
(184, 'Jean Carlos Pestaña', 'ZAG', 70),
(184, 'Jermein Peña', 'ZAG', 70),
(184, 'Daniel Rivera', 'ZAG', 69),
(184, 'Edwin Herrera', 'LD', 70),
(184, 'Yeison Suárez', 'LE', 70),
(184, 'Juan David Ríos', 'VOL', 68),
(184, 'Guillermo Celis', 'VOL', 68),
(184, 'Jesús Rivas', 'MC', 70),
(184, 'Jannenson Sarmiento', 'MAT', 70),
(184, 'Deiber Caicedo', 'PE', 70),
(184, 'Joel Canchimbo', 'PD', 72),
(184, 'Cristian Barrios', 'PD', 71),
(184, 'Guillermo Paiva', 'ATA', 70),
(184, 'Luis Muriel', 'ATA', 72);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 184 AND nome = 'Edwin Herrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 184 AND nome = 'Yeison Suárez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 184 AND nome = 'Juan David Ríos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 184 AND nome = 'Guillermo Celis';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 184 AND nome = 'Jesús Rivas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 184 AND nome = 'Jesús Rivas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 184 AND nome = 'Jannenson Sarmiento';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 184 AND nome = 'Deiber Caicedo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 184 AND nome = 'Deiber Caicedo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 184 AND nome = 'Joel Canchimbo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 184 AND nome = 'Joel Canchimbo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 184 AND nome = 'Cristian Barrios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 184 AND nome = 'Cristian Barrios';

-- ---- Universitario (Clube, Peru) ------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(185, 'Universitario', 'escudos/universitario.webp', 'Peru', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '3-5-2', cor_principal = '#F2E8C9' WHERE id_time_real = 185;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 185;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(185, 'Diego Romero', 'GOL', 71),
(185, 'Miguel Vargas', 'GOL', 69),
(185, 'Anderson Santamaría', 'ZAG', 69),
(185, 'Williams Riveros', 'ZAG', 68),
(185, 'Caín Fara', 'ZAG', 68),
(185, 'César Inga', 'LE', 71),
(185, 'Jorge Gutiérrez', 'LE', 70),
(185, 'Jorge Murrugarra', 'VOL', 69),
(185, 'Juan Manuel Requena', 'VOL', 69),
(185, 'Jairo Concha', 'MC', 72),
(185, 'Adrián Quiroz', 'MC', 69),
(185, 'Piero Quispe', 'MAT', 72),
(185, 'Bryan Reyna', 'PE', 69),
(185, 'Andy Polo', 'MD', 70),
(185, 'Álex Valera', 'ATA', 71),
(185, 'José Rivera', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 185 AND nome = 'César Inga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 185 AND nome = 'Jorge Gutiérrez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 185 AND nome = 'Jorge Murrugarra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 185 AND nome = 'Juan Manuel Requena';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 185 AND nome = 'Jairo Concha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 185 AND nome = 'Jairo Concha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 185 AND nome = 'Adrián Quiroz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 185 AND nome = 'Adrián Quiroz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 185 AND nome = 'Piero Quispe';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 185 AND nome = 'Bryan Reyna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 185 AND nome = 'Bryan Reyna';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 185 AND nome = 'Andy Polo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 185 AND nome = 'Andy Polo';

-- ---- Independiente Medellín (Clube, Colômbia) -----------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(186, 'Independiente Medellín', 'escudos/independiente_medellin.webp', 'Colômbia', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#C8102E' WHERE id_time_real = 186;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 186;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(186, 'Salvador Ichazo', 'GOL', 68),
(186, 'Eder Chaux', 'GOL', 68),
(186, 'Kevin Mantilla', 'ZAG', 71),
(186, 'Joaquín Varela', 'ZAG', 69),
(186, 'Alfonso Simarra', 'ZAG', 68),
(186, 'Esneyder Mena', 'LD', 70),
(186, 'Jhan Mena', 'LE', 68),
(186, 'Halam Loboa', 'VOL', 72),
(186, 'Diego Moreno', 'VOL', 69),
(186, 'Léider Berrío', 'MC', 69),
(186, 'Juan Fernando Quintero', 'MAT', 74),
(186, 'Agustín Martegani', 'MAT', 70),
(186, 'John Edwin Montaño', 'PD', 71),
(186, 'Juan Córdoba', 'PD', 70),
(186, 'Jeison Medina', 'ATA', 69),
(186, 'Carlos Lucumí', 'ATA', 69);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 186 AND nome = 'Esneyder Mena';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 186 AND nome = 'Jhan Mena';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 186 AND nome = 'Halam Loboa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 186 AND nome = 'Diego Moreno';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 186 AND nome = 'Léider Berrío';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 186 AND nome = 'Léider Berrío';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 186 AND nome = 'Juan Fernando Quintero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 186 AND nome = 'Agustín Martegani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 186 AND nome = 'John Edwin Montaño';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 186 AND nome = 'John Edwin Montaño';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 186 AND nome = 'Juan Córdoba';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 186 AND nome = 'Juan Córdoba';

-- ---- Sporting Cristal (Clube, Peru) ---------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(187, 'Sporting Cristal', 'escudos/sporting_cristal.webp', 'Peru', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#6CB4E4' WHERE id_time_real = 187;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 187;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(187, 'Diego Enríquez', 'GOL', 71),
(187, 'Renato Solís', 'GOL', 68),
(187, 'Rafael Lutiger', 'ZAG', 70),
(187, 'Luis Abram', 'ZAG', 70),
(187, 'Miguel Araujo', 'ZAG', 69),
(187, 'Leandro Sosa', 'LD', 69),
(187, 'Cristiano', 'LE', 68),
(187, 'Agustín Álvarez', 'VOL', 69),
(187, 'Martín Távara', 'MC', 70),
(187, 'Ian Wisdom', 'MC', 70),
(187, 'Maxloren Castro', 'PE', 71),
(187, 'Juan Manuel Cuesta', 'PE', 70),
(187, 'Santiago González', 'PD', 72),
(187, 'Luis Iberico', 'ATA', 68),
(187, 'Michael Hoyos', 'ATA', 68),
(187, 'Gerson Castillo', 'VOL', 66);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 187 AND nome = 'Leandro Sosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 187 AND nome = 'Cristiano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 187 AND nome = 'Agustín Álvarez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 187 AND nome = 'Martín Távara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 187 AND nome = 'Martín Távara';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 187 AND nome = 'Ian Wisdom';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 187 AND nome = 'Ian Wisdom';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 187 AND nome = 'Maxloren Castro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 187 AND nome = 'Maxloren Castro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 187 AND nome = 'Juan Manuel Cuesta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 187 AND nome = 'Juan Manuel Cuesta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 187 AND nome = 'Santiago González';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 187 AND nome = 'Santiago González';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 187 AND nome = 'Gerson Castillo';

-- ---- Coquimbo Unido (Clube, Chile) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(188, 'Coquimbo Unido', 'escudos/coquimbo_unido.webp', 'Chile', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#FFD100' WHERE id_time_real = 188;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 188;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(188, 'Gonzalo Flores', 'GOL', 68),
(188, 'Diego Sánchez', 'GOL', 66),
(188, 'Benjamín Gazzolo', 'ZAG', 70),
(188, 'Elvis Hernández', 'ZAG', 69),
(188, 'Manuel Fernández', 'ZAG', 66),
(188, 'Francisco Salinas', 'LD', 72),
(188, 'Sebastián Cabrera', 'LE', 70),
(188, 'Sebastián Galani', 'VOL', 71),
(188, 'Salvador Cordero', 'VOL', 68),
(188, 'Matías Zepeda', 'MC', 69),
(188, 'Guido Vadalá', 'MAT', 70),
(188, 'Benjamín Chandía', 'PE', 72),
(188, 'Cristián Zavala', 'PD', 71),
(188, 'Alejandro Azócar', 'PD', 70),
(188, 'Nicolás Johansen', 'ATA', 70),
(188, 'Facundo Pons', 'ATA', 68);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 188 AND nome = 'Francisco Salinas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 188 AND nome = 'Sebastián Cabrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 188 AND nome = 'Sebastián Galani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 188 AND nome = 'Salvador Cordero';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 188 AND nome = 'Matías Zepeda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 188 AND nome = 'Matías Zepeda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 188 AND nome = 'Guido Vadalá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 188 AND nome = 'Benjamín Chandía';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 188 AND nome = 'Benjamín Chandía';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 188 AND nome = 'Cristián Zavala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 188 AND nome = 'Cristián Zavala';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 188 AND nome = 'Alejandro Azócar';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 188 AND nome = 'Alejandro Azócar';

-- ---- Deportes Tolima (Clube, Colômbia) ------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(189, 'Deportes Tolima', 'escudos/deportes_tolima.webp', 'Colômbia', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#7A1E2C' WHERE id_time_real = 189;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 189;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(189, 'Miguel Ortega', 'GOL', 69),
(189, 'Neto Volpi', 'GOL', 68),
(189, 'Jan Ángulo', 'ZAG', 70),
(189, 'Anderson Angulo', 'ZAG', 69),
(189, 'Juan José Mera', 'ZAG', 69),
(189, 'Cristian Arrieta', 'LD', 69),
(189, 'Junior Hernández', 'LE', 70),
(189, 'Sebastián Guzmán', 'VOL', 70),
(189, 'Homer Martínez', 'VOL', 70),
(189, 'Brayan Rovira', 'VOL', 70),
(189, 'Luis Sánchez', 'MAT', 70),
(189, 'Kelvin Flórez', 'PE', 70),
(189, 'Luis Sandoval', 'ATA', 70),
(189, 'Jorge Hurtado', 'ATA', 70),
(189, 'Sergio Aguayo', 'ATA', 70),
(189, 'Adrián Parra', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 189 AND nome = 'Cristian Arrieta';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 189 AND nome = 'Junior Hernández';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 189 AND nome = 'Sebastián Guzmán';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 189 AND nome = 'Homer Martínez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 189 AND nome = 'Brayan Rovira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 189 AND nome = 'Luis Sánchez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 189 AND nome = 'Kelvin Flórez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 189 AND nome = 'Kelvin Flórez';

-- ---- Independiente Santa Fe (Clube, Colômbia) -----------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(190, 'Independiente Santa Fe', 'escudos/independiente_santa_fe.webp', 'Colômbia', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#C8102E' WHERE id_time_real = 190;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 190;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(190, 'Andrés Mosquera Marmolejo', 'GOL', 68),
(190, 'Juan Espitia', 'GOL', 68),
(190, 'Kevin Balanta', 'ZAG', 71),
(190, 'Víctor Moreno', 'ZAG', 69),
(190, 'Iván Scarpeta', 'ZAG', 68),
(190, 'Luis Palacios', 'LD', 69),
(190, 'Christian Mafla', 'LE', 68),
(190, 'Jhojan Torres', 'VOL', 70),
(190, 'Yilmar Velásquez', 'VOL', 70),
(190, 'Ewil Murillo', 'VOL', 70),
(190, 'Kilian Toscano', 'VOL', 69),
(190, 'Alexis Zapata', 'MAT', 69),
(190, 'Emerson Rodríguez', 'PE', 71),
(190, 'Jáder Obrian', 'PD', 70),
(190, 'Nahuel Bustos', 'ATA', 71),
(190, 'Franco Fagúndez', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 190 AND nome = 'Luis Palacios';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 190 AND nome = 'Christian Mafla';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 190 AND nome = 'Jhojan Torres';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 190 AND nome = 'Yilmar Velásquez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 190 AND nome = 'Ewil Murillo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 190 AND nome = 'Kilian Toscano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 190 AND nome = 'Alexis Zapata';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 190 AND nome = 'Emerson Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 190 AND nome = 'Emerson Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 190 AND nome = 'Jáder Obrian';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 190 AND nome = 'Jáder Obrian';

-- ---- Bolívar (Clube, Bolívia) ---------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(191, 'Bolívar', 'escudos/bolivar.webp', 'Bolívia', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#6CB4E4' WHERE id_time_real = 191;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 191;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(191, 'Carlos Lampe', 'GOL', 68),
(191, 'Juan José López', 'GOL', 67),
(191, 'Xavier Arreaga', 'ZAG', 69),
(191, 'Leonardo Zabala', 'ZAG', 69),
(191, 'José Sagredo', 'ZAG', 68),
(191, 'Luis Paz', 'LD', 70),
(191, 'Escleizon Freita', 'LD', 70),
(191, 'Heiden Butrón', 'LE', 66),
(191, 'Ervin Vaca', 'VOL', 70),
(191, 'Carlos Sejas', 'VOL', 69),
(191, 'Robson Matheus', 'MC', 70),
(191, 'Jhon Velásquez', 'MAT', 70),
(191, 'Billy Arce', 'PE', 69),
(191, 'Erwin Saavedra', 'MD', 68),
(191, 'Bruno Miranda', 'ATA', 71),
(191, 'Dorny Romero', 'ATA', 70);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 191 AND nome = 'Luis Paz';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 191 AND nome = 'Escleizon Freita';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 191 AND nome = 'Heiden Butrón';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 191 AND nome = 'Ervin Vaca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 191 AND nome = 'Carlos Sejas';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 191 AND nome = 'Robson Matheus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 191 AND nome = 'Robson Matheus';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 191 AND nome = 'Jhon Velásquez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 191 AND nome = 'Billy Arce';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 191 AND nome = 'Billy Arce';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 191 AND nome = 'Erwin Saavedra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 191 AND nome = 'Erwin Saavedra';

-- ---- Cusco (Clube, Peru) --------------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(192, 'Cusco', 'escudos/cusco.webp', 'Peru', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#1A1A1A' WHERE id_time_real = 192;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 192;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(192, 'Pedro Díaz', 'GOL', 69),
(192, 'Andy Vidal', 'GOL', 68),
(192, 'Carlos Gamarra', 'ZAG', 69),
(192, 'Gu-rum Choi', 'ZAG', 69),
(192, 'Aldair Fuentes', 'ZAG', 68),
(192, 'Marlon Ruidías', 'LD', 69),
(192, 'Ricardo Lagos', 'LE', 68),
(192, 'Oswaldo Valenzuela', 'VOL', 69),
(192, 'Miguel Aucca', 'VOL', 69),
(192, 'Carlo Diez', 'VOL', 68),
(192, 'Diego Soto', 'MC', 69),
(192, 'Iván Colman', 'MAT', 69),
(192, 'Lucas Colitto', 'PE', 68),
(192, 'Joel Herrera', 'PD', 68),
(192, 'Facundo Callejo', 'ATA', 68),
(192, 'Juan Manuel Tévez', 'ATA', 66);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 192 AND nome = 'Marlon Ruidías';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 192 AND nome = 'Ricardo Lagos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 192 AND nome = 'Oswaldo Valenzuela';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 192 AND nome = 'Miguel Aucca';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 192 AND nome = 'Carlo Diez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 192 AND nome = 'Diego Soto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 192 AND nome = 'Diego Soto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 192 AND nome = 'Iván Colman';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 192 AND nome = 'Lucas Colitto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 192 AND nome = 'Lucas Colitto';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 192 AND nome = 'Joel Herrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 192 AND nome = 'Joel Herrera';

-- ---- Deportivo La Guaira (Clube, Venezuela) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(193, 'Deportivo La Guaira', 'escudos/deportivo_la_guaira.webp', 'Venezuela', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-3-3', cor_principal = '#F28C28' WHERE id_time_real = 193;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 193;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(193, 'Cristopher Varela', 'GOL', 69),
(193, 'Jorge Sánchez', 'GOL', 68),
(193, 'Carlos Rojas', 'ZAG', 69),
(193, 'Carlos Rivero', 'ZAG', 67),
(193, 'Guillermo Ortiz', 'ZAG', 67),
(193, 'Luis Casimiro Peña', 'LD', 68),
(193, 'Genderson Ascanio', 'LE', 68),
(193, 'Rommell Ibarra', 'VOL', 69),
(193, 'José Correa', 'VOL', 69),
(193, 'Carlos Faya', 'MC', 69),
(193, 'Juan Perdomo', 'MC', 69),
(193, 'Juan Castellano', 'MAT', 69),
(193, 'Jesús González', 'PE', 69),
(193, 'Sebastián Zeballos', 'PD', 69),
(193, 'Flabián Londoño', 'ATA', 69),
(193, 'José Alí Meza', 'ATA', 67);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 193 AND nome = 'Luis Casimiro Peña';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 193 AND nome = 'Genderson Ascanio';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 193 AND nome = 'Rommell Ibarra';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 193 AND nome = 'José Correa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 193 AND nome = 'Carlos Faya';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 193 AND nome = 'Carlos Faya';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 193 AND nome = 'Juan Perdomo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 193 AND nome = 'Juan Perdomo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 193 AND nome = 'Juan Castellano';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 193 AND nome = 'Jesús González';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 193 AND nome = 'Jesús González';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 193 AND nome = 'Sebastián Zeballos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 193 AND nome = 'Sebastián Zeballos';

-- ---- Universidad Central (Clube, Venezuela) -------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(194, 'Universidad Central', 'escudos/universidad_central.webp', 'Venezuela', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-2-3-1', cor_principal = '#0B3D91' WHERE id_time_real = 194;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 194;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(194, 'Giancarlo Schiavone', 'GOL', 67),
(194, 'Rafael Romo', 'GOL', 67),
(194, 'Gonzalo Mottes', 'ZAG', 68),
(194, 'Williams Velásquez', 'ZAG', 68),
(194, 'Jorge Hernández', 'ZAG', 67),
(194, 'Kendrys Silva', 'LD', 68),
(194, 'Daniel Carrillo', 'LE', 68),
(194, 'Francisco Solé', 'VOL', 70),
(194, 'Alexander González', 'VOL', 68),
(194, 'Vicente Rodríguez', 'MC', 68),
(194, 'Williams Lugo', 'MAT', 68),
(194, 'Edwin Mosquera', 'PE', 68),
(194, 'Daniel De Sousa', 'PE', 68),
(194, 'Samuel Sosa', 'PD', 70),
(194, 'Juan Camilo Zapata', 'ATA', 69),
(194, 'Roberto Sarli', 'ATA', 67);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 194 AND nome = 'Kendrys Silva';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 194 AND nome = 'Daniel Carrillo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 194 AND nome = 'Francisco Solé';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 194 AND nome = 'Alexander González';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 194 AND nome = 'Vicente Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 194 AND nome = 'Vicente Rodríguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 194 AND nome = 'Williams Lugo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 194 AND nome = 'Edwin Mosquera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 194 AND nome = 'Edwin Mosquera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 194 AND nome = 'Daniel De Sousa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 194 AND nome = 'Daniel De Sousa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 194 AND nome = 'Samuel Sosa';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 194 AND nome = 'Samuel Sosa';

-- ---- Always Ready (Clube, Bolívia) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(195, 'Always Ready', 'escudos/always_ready.webp', 'Bolívia', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#F2F2F2' WHERE id_time_real = 195;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Outros clubes') WHERE id_time_real = 195;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(195, 'Alain Baroja', 'GOL', 66),
(195, 'Saidt Mustafá', 'GOL', 66),
(195, 'Richet Gómez', 'ZAG', 69),
(195, 'Edisson Restrepo', 'ZAG', 68),
(195, 'Alex Rambal', 'ZAG', 68),
(195, 'Nicolás Villarroel', 'ZAG', 67),
(195, 'Carlitos Rodriguez', 'LD', 69),
(195, 'Damian Medina', 'LD', 67),
(195, 'José Herrera', 'VOL', 68),
(195, 'Alvaro Quiroga', 'VOL', 68),
(195, 'Ramon', 'MC', 67),
(195, 'Dario Torrico', 'MAT', 70),
(195, 'Jesús Maraude', 'MAT', 69),
(195, 'Javier Uzeda', 'PD', 68),
(195, 'Carmelo Algarañaz', 'ATA', 68),
(195, 'Juan Godoy', 'ATA', 68);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 195 AND nome = 'Carlitos Rodriguez';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 195 AND nome = 'Damian Medina';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 195 AND nome = 'José Herrera';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 195 AND nome = 'Alvaro Quiroga';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 195 AND nome = 'Ramon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 195 AND nome = 'Ramon';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 195 AND nome = 'Dario Torrico';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 195 AND nome = 'Jesús Maraude';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 195 AND nome = 'Javier Uzeda';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 195 AND nome = 'Javier Uzeda';

-- ---- Milan 1989 (Clube, Itália) -------------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(196, 'Milan 1989', 'escudos/milan.webp', 'Itália', 'Clube');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '4-4-2', cor_principal = '#E1001A' WHERE id_time_real = 196;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Times Especiais') WHERE id_time_real = 196;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(196, 'Giovanni Galli', 'GOL', 85),
(196, 'Andrea Pazzagli', 'GOL', 76),
(196, 'Franco Baresi', 'ZAG', 93),
(196, 'Alessandro Costacurta', 'ZAG', 86),
(196, 'Filippo Galli', 'ZAG', 82),
(196, 'Paolo Maldini', 'LE', 89),
(196, 'Mauro Tassotti', 'LD', 86),
(196, 'Frank Rijkaard', 'VOL', 93),
(196, 'Carlo Ancelotti', 'MC', 87),
(196, 'Roberto Donadoni', 'MD', 88),
(196, 'Alberico Evani', 'ME', 82),
(196, 'Angelo Colombo', 'MD', 80),
(196, 'Ruud Gullit', 'MAT', 97),
(196, 'Marco van Basten', 'ATA', 95),
(196, 'Pietro Paolo Virdis', 'ATA', 83),
(196, 'Daniele Massaro', 'ATA', 81);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 196 AND nome = 'Franco Baresi';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 196 AND nome = 'Paolo Maldini';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 196 AND nome = 'Mauro Tassotti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 196 AND nome = 'Frank Rijkaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 196 AND nome = 'Frank Rijkaard';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 196 AND nome = 'Carlo Ancelotti';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 196 AND nome = 'Roberto Donadoni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 196 AND nome = 'Roberto Donadoni';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 196 AND nome = 'Alberico Evani';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 196 AND nome = 'Angelo Colombo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 196 AND nome = 'Ruud Gullit';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 196 AND nome = 'Ruud Gullit';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 196 AND nome = 'Daniele Massaro';

-- ---- França 1998 (Selecao, França) ----------------------------
-- Entra DEPOIS dos times anteriores de proposito: assim os ids dos jogadores
-- acima nao mudam. As posicoes secundarias usam o nome (sem ids fixos).
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, tipo) VALUES
(197, 'França 1998', 'escudos/franca.webp', 'França', 'Selecao');
-- Esquema que melhor encaixa no elenco (ver melhorEsquemaDoElenco(), em php/includes/funcoes.php) e cor da camisa
UPDATE times_reais SET esquema_padrao = '5-3-2', cor_principal = '#1F3F8F' WHERE id_time_real = 197;
UPDATE times_reais SET id_liga = (SELECT id_liga FROM ligas WHERE nome_liga = 'Times Especiais') WHERE id_time_real = 197;

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(197, 'Fabien Barthez', 'GOL', 89),
(197, 'Bernard Lama', 'GOL', 82),
(197, 'Lilian Thuram', 'LD', 91),
(197, 'Marcel Desailly', 'ZAG', 91),
(197, 'Laurent Blanc', 'ZAG', 89),
(197, 'Frank Leboeuf', 'ZAG', 84),
(197, 'Bixente Lizarazu', 'LE', 89),
(197, 'Didier Deschamps', 'VOL', 88),
(197, 'Emmanuel Petit', 'VOL', 87),
(197, 'Patrick Vieira', 'VOL', 84),
(197, 'Christian Karembeu', 'MC', 84),
(197, 'Zinédine Zidane', 'MAT', 97),
(197, 'Youri Djorkaeff', 'MAT', 87),
(197, 'Thierry Henry', 'PE', 84),
(197, 'Christophe Dugarry', 'ATA', 82),
(197, 'Stéphane Guivarc''h', 'ATA', 80);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 197 AND nome = 'Lilian Thuram';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 197 AND nome = 'Marcel Desailly';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ME' FROM jogadores WHERE id_time_real = 197 AND nome = 'Bixente Lizarazu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 197 AND nome = 'Didier Deschamps';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 197 AND nome = 'Emmanuel Petit';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 197 AND nome = 'Patrick Vieira';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 197 AND nome = 'Christian Karembeu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MD' FROM jogadores WHERE id_time_real = 197 AND nome = 'Christian Karembeu';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 197 AND nome = 'Zinédine Zidane';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 197 AND nome = 'Youri Djorkaeff';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 197 AND nome = 'Thierry Henry';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MAT' FROM jogadores WHERE id_time_real = 197 AND nome = 'Christophe Dugarry';

-- ---------------------------------------------------------------------
-- POSICOES SECUNDARIAS
-- Cada jogador pode ter de 0 a 3 posicoes secundarias, onde rende o over
-- TOTAL (sem desconto de fora de posicao). Quem nao aparece aqui nao tem
-- nenhuma. Vem do Transfermarkt, filtrado pelo que faz sentido para a
-- posicao natural. Os ids seguem a ordem de insercao dos jogadores acima.
-- ---------------------------------------------------------------------
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) VALUES
-- Corinthians
(2, 'MD'),                                 -- Matheuzinho (LD)
(5, 'ME'),                                 -- Matheus Bidu (LE)
(6, 'MC'), (6, 'ZAG'),                     -- Raniele (VOL)
(7, 'MC'),                                 -- Allan (VOL)
(8, 'MC'), (8, 'ATA'),                     -- Rodrigo Garro (MAT)
(9, 'MAT'), (9, 'VOL'),                    -- Breno Bidon (MC)
(10, 'PE'), (10, 'PD'),                    -- Jesse Lingard (MAT)
(11, 'MAT'),                               -- André Carrillo (MC)
(13, 'PE'),                                -- Memphis Depay (ATA)
-- Milan
(18, 'PD'),                                -- A. Saelemaekers (LD)
(19, 'LD'),                                -- Fikayo Tomori (ZAG)
(21, 'ME'),                                -- Pervis Estupiñán (LE)
(23, 'MC'),                                -- Ismaël Bennacer (VOL)
(24, 'VOL'), (24, 'MAT'),                  -- Adrien Rabiot (MC)
(25, 'MAT'), (25, 'VOL'),                  -- R. Loftus-Cheek (MC)
(26, 'PE'), (26, 'MAT'),                   -- Christian Pulisic (PD)
(27, 'PE'), (27, 'MD'),                    -- Samuel Chukwueze (PD)
(28, 'ATA'),                               -- Rafael Leão (PE)
(29, 'MAT'), (29, 'PE'),                   -- C. Nkunku (ATA)
-- São Paulo
(34, 'ZAG'),                               -- Wendell (LD)
(37, 'ZAG'),                               -- Enzo Díaz (LE)
(38, 'MC'),                                -- Pablo Maia (VOL)
(39, 'MAT'), (39, 'VOL'),                  -- Marcos Antônio (MC)
(40, 'VOL'), (40, 'MD'),                   -- Damián Bobadilla (MC)
(41, 'PE'), (41, 'MAT'),                   -- Lucas Moura (PD)
(43, 'PD'), (43, 'ATA'),                   -- Ferreirinha (PE)
(45, 'MD'), (45, 'LE'),                    -- Cédric Soares (LD)
(47, 'MD'), (47, 'PE'),                    -- Artur (PD)
(48, 'MAT'),                               -- Luciano (ATA)
-- Barcelona
(50, 'ZAG'),                               -- Jules Koundé (LD)
(52, 'LD'), (52, 'VOL'),                   -- Eric García (ZAG)
(53, 'PE'),                                -- Alejandro Balde (LE)
(54, 'VOL'),                               -- Frenkie de Jong (MC)
(55, 'MAT'),                               -- Pedri (MC)
(56, 'PE'), (56, 'ATA'),                   -- Dani Olmo (MAT)
(57, 'PE'),                                -- Lamine Yamal (PD)
(58, 'MC'),                                -- Rodri (VOL)
(59, 'PE'),                                -- Raphinha (PD)
(61, 'VOL'),                               -- Andreas Christensen (ZAG)
(62, 'LE'),                                -- João Cancelo (LD)
(64, 'PD'), (64, 'ATA'),                   -- Anthony Gordon (PE)
-- Base Global
(72, 'MC'), (72, 'ZAG'),                   -- Tarcísio Bueno (VOL)
-- Santos
(83, 'MD'), (83, 'PD'),                    -- Rodinei (LD)
(84, 'LE'),                                -- Luan Peres (ZAG)
(86, 'VOL'),                               -- Willian Arão (ZAG)
(88, 'MC'),                                -- Gabriel Menino (VOL)
(91, 'MD'),                                -- Gabriel Bontempo (MAT)
(92, 'MAT'), (92, 'ATA'),                  -- Rollheiser (PD)
(93, 'PE'), (93, 'ATA'),                   -- Neymar (MAT)
(94, 'PE'), (94, 'PD'),                    -- Philippe Coutinho (MAT)
(95, 'PD'),                                -- Everton Cebolinha (ATA)
(96, 'PD'),                                -- Gabigol (ATA)
-- Brasil
(99, 'ME'),                                -- Douglas Santos (LE)
(100, 'ME'), (100, 'ZAG'),                 -- Alex Sandro (LE)
(101, 'LD'), (101, 'VOL'),                 -- Marquinhos (ZAG)
(104, 'VOL'),                              -- Bruno Guimarães (MC)
(105, 'MC'), (105, 'ZAG'),                 -- Casemiro (VOL)
(106, 'MAT'), (106, 'VOL'),                -- Éderson (MC)
(107, 'MC'), (107, 'ME'),                  -- Lucas Paquetá (MAT)
(108, 'ATA'), (108, 'PE'),                 -- Neymar (MAT)
(109, 'ATA'),                              -- Vinícius Júnior (PE)
(110, 'PD'), (110, 'PE'),                  -- Raphinha (ATA)
(111, 'PE'),                               -- Matheus Cunha (ATA)
(112, 'PD'),                               -- Gabriel Martinelli (PE)
-- França
(115, 'ZAG'),                              -- Jules Koundé (LD)
(116, 'ME'), (116, 'ZAG'),                 -- Theo Hernández (LE)
(120, 'MC'), (120, 'ZAG'),                 -- Aurélien Tchouaméni (VOL)
(121, 'VOL'),                              -- Warren Zaïre-Emery (MC)
(122, 'MAT'), (122, 'VOL'),                -- Adrien Rabiot (MC)
(123, 'PD'), (123, 'PE'),                  -- Rayan Cherki (MAT)
(124, 'MAT'), (124, 'VOL'),                -- Manu Koné (MC)
(125, 'PD'), (125, 'PE'),                  -- Kylian Mbappé (ATA)
(126, 'PD'), (126, 'PE'),                  -- Ousmane Dembélé (ATA)
(127, 'MAT'),                              -- Michael Olise (PD)
(128, 'MAT'), (128, 'PE'),                 -- Désiré Doué (PD)
-- Portugal
(131, 'LE'),                               -- João Cancelo (LD)
(135, 'LE'), (135, 'VOL'),                 -- Renato Veiga (ZAG)
(136, 'MC'),                               -- Vitinha (VOL)
(137, 'VOL'),                              -- João Neves (MC)
(138, 'ATA'), (138, 'MC'),                 -- Bruno Fernandes (MAT)
(139, 'MC'), (139, 'PD'),                  -- Bernardo Silva (MAT)
(140, 'MC'),                               -- Rúben Neves (VOL)
(141, 'PD'), (141, 'PE'),                  -- Cristiano Ronaldo (ATA)
(142, 'ATA'),                              -- Rafael Leão (PE)
(143, 'MD'), (143, 'PE'),                  -- Pedro Neto (PD)
(144, 'ATA'), (144, 'PE'),                 -- Francisco Conceição (PD)
-- Brasil 2002
(147, 'PD'),                               -- Cafu (LD)
(148, 'PE'),                               -- Roberto Carlos (LE)
(149, 'VOL'),                              -- Lúcio (ZAG)
(150, 'VOL'),                              -- Roque Júnior (ZAG)
(151, 'VOL'),                              -- Edmílson (ZAG)
(152, 'LE'), (152, 'PD'),                  -- Belletti (LD)
(153, 'MC'), (153, 'ZAG'),                 -- Gilberto Silva (VOL)
(154, 'MAT'), (154, 'VOL'),                -- Kléberson (MC)
(155, 'ATA'), (155, 'MAT'), (155, 'PD'),   -- Ronaldinho Gaúcho (PE)
(156, 'MAT'),                              -- Kaká (MC)
(157, 'MC'),                               -- Vampeta (VOL)
(158, 'MAT'),                              -- Ronaldo (ATA)
(159, 'ATA'), (159, 'PE'),                 -- Rivaldo (MAT)
(160, 'MAT'), (160, 'PD'),                 -- Denílson (PE)
-- Holanda
(163, 'MD'),                               -- Denzel Dumfries (LD)
(164, 'ZAG'),                              -- Jorrel Hato (LE)
(166, 'LE'),                               -- Micky van de Ven (ZAG)
(168, 'MC'),                               -- Ryan Gravenberch (VOL)
(169, 'VOL'),                              -- Frenkie de Jong (MC)
(170, 'MAT'), (170, 'VOL'),                -- Tijjani Reijnders (MC)
(171, 'ZAG'),                              -- Teun Koopmeiners (VOL)
(172, 'PD'), (172, 'PE'),                  -- Justin Kluivert (MAT)
(173, 'ATA'), (173, 'PD'),                 -- Cody Gakpo (PE)
(174, 'PD'), (174, 'PE'),                  -- Donyell Malen (ATA)
(175, 'PE'),                               -- Memphis Depay (ATA)
(176, 'ATA'), (176, 'PD'),                 -- Noa Lang (PE)
-- Arsenal
(180, 'ZAG'),                              -- Ben White (LD)
(182, 'LE'),                               -- Jurriën Timber (ZAG)
(183, 'ZAG'),                              -- Riccardo Calafiori (LE)
(184, 'PD'), (184, 'MC'),                  -- Martin Ødegaard (MAT)
(185, 'PE'), (185, 'MC'),                  -- Eberechi Eze (MAT)
(186, 'MAT'),                              -- Mikel Merino (MC)
(187, 'MC'),                               -- Martín Zubimendi (VOL)
(188, 'VOL'),                              -- Bruno Guimarães (MC)
(189, 'ZAG'),                              -- Declan Rice (VOL)
(190, 'PE'), (190, 'MD'),                  -- Bukayo Saka (PD)
(192, 'MAT'), (192, 'PD'),                 -- Kai Havertz (ATA)
-- Flamengo
(195, 'VOL'),                              -- Léo Ortiz (ZAG)
(198, 'ME'), (198, 'ZAG'),                 -- Alex Sandro (LE)
(199, 'MD'), (199, 'ZAG'),                 -- Emerson Royal (LD)
(200, 'PE'), (200, 'PD'),                  -- Giorgian de Arrascaeta (MAT)
(201, 'MC'), (201, 'ME'),                  -- Lucas Paquetá (MAT)
(202, 'MAT'), (202, 'ME'),                 -- Nicolás de la Cruz (MC)
(203, 'MC'),                               -- Jorginho (VOL)
(204, 'MC'), (204, 'ZAG'),                 -- Erick Pulgar (VOL)
(206, 'ME'),                               -- Samuel Lino (PE)
(207, 'PE'), (207, 'MAT'),                 -- Luiz Araújo (PD)
(208, 'PE'), (208, 'ATA'),                 -- Gonzalo Plata (PD)
-- Real Madrid
(211, 'ME'),                               -- Marc Cucurella (LE)
(212, 'LD'),                               -- Éder Militão (ZAG)
(216, 'MC'), (216, 'ME'),                  -- Jude Bellingham (MAT)
(217, 'MD'),                               -- Federico Valverde (MC)
(219, 'MC'), (219, 'ZAG'),                 -- Aurélien Tchouaméni (VOL)
(220, 'PD'), (220, 'MC'),                  -- Arda Güler (MAT)
(221, 'PE'), (221, 'PD'),                  -- Kylian Mbappé (ATA)
(222, 'ATA'),                              -- Vinícius Júnior (PE)
(223, 'PE'), (223, 'ATA'),                 -- Rodrygo (PD)
(224, 'PD'),                               -- Endrick (ATA)
-- PSG
(227, 'MD'), (227, 'LE'),                  -- Achraf Hakimi (LD)
(228, 'LE'), (228, 'VOL'),                 -- Lucas Beraldo (ZAG)
(229, 'VOL'), (229, 'LD'),                 -- Marquinhos (ZAG)
(233, 'VOL'), (233, 'MAT'),                -- Fabián Ruiz (MC)
(234, 'MAT'),                              -- Vitinha (MC)
(235, 'VOL'),                              -- Warren Zaïre-Emery (MC)
(237, 'ATA'), (237, 'PD'),                 -- Khvicha Kvaratskhelia (PE)
(238, 'PE'),                               -- Ousmane Dembélé (PD)
(239, 'MAT'), (239, 'PE'),                 -- Désiré Doué (PD)
(240, 'PE'), (240, 'PD'),                  -- Ferran Torres (ATA)
-- Bayern de Munique
(247, 'PE'), (247, 'ME'),                  -- Alphonso Davies (LE)
(248, 'ME'),                               -- Nathaniel Brown (LE)
(249, 'MC'),                               -- Joshua Kimmich (VOL)
(250, 'MC'), (250, 'PE'),                  -- Jamal Musiala (MAT)
(251, 'MC'),                               -- Aleksandar Pavlović (VOL)
(252, 'ATA'), (252, 'MC'),                 -- Ismael Saibari (MAT)
(256, 'PE'),                               -- Serge Gnabry (PD)
-- Manchester City
(260, 'VOL'),                              -- Marc Guéhi (ZAG)
(263, 'LD'),                               -- Abdukodir Khusanov (ZAG)
(264, 'VOL'), (264, 'MAT'),                -- Enzo Fernández (MC)
(265, 'PD'), (265, 'PE'),                  -- Rayan Cherki (MAT)
(266, 'PE'), (266, 'PD'),                  -- Phil Foden (MAT)
(267, 'MAT'),                              -- Elliot Anderson (MC)
(270, 'PE'), (270, 'ATA'),                 -- Antoine Semenyo (PD)
(271, 'PD'), (271, 'ME'),                  -- Jérémy Doku (PE)
(272, 'MAT'),                              -- Iliman Ndiaye (PD)
-- Inter de Milão
(276, 'ME'), (276, 'ZAG'),                 -- Federico Dimarco (LE)
(277, 'LD'), (277, 'LE'),                  -- Manuel Akanji (ZAG)
(278, 'LD'), (278, 'VOL'),                 -- John Stones (ZAG)
(280, 'VOL'), (280, 'MAT'),                -- Nicolò Barella (MC)
(281, 'MC'),                               -- Hakan Çalhanoğlu (VOL)
(282, 'MAT'), (282, 'VOL'),                -- Piotr Zieliński (MC)
(283, 'MAT'),                              -- Henrikh Mkhitaryan (MC)
(284, 'MAT'), (284, 'VOL'),                -- Curtis Jones (MC)
(286, 'PE'),                               -- Marcus Thuram (ATA)
-- Red Bull Bragantino
(291, 'MD'), (291, 'LE'),                  -- Agustín Sant'Anna (LD)
(296, 'MC'), (296, 'PD'),                  -- Rodriguinho (MAT)
(297, 'MC'),                               -- Fabinho (VOL)
(298, 'VOL'),                              -- Ignacio Sosa (MC)
(299, 'MAT'), (299, 'VOL'),                -- Eric Ramires (MC)
(300, 'MC'),                               -- Gabriel (VOL)
(302, 'PE'), (302, 'MAT'),                 -- Lucas Barbosa (PD)
(303, 'MAT'), (303, 'PD'),                 -- Henry Mosquera (PE)
-- Palmeiras
(307, 'MD'), (307, 'ZAG'),                 -- Agustín Giay (LD)
(308, 'ME'), (308, 'ZAG'),                 -- Joaquín Piquerez (LE)
(310, 'LE'),                               -- Alexander Barboza (ZAG)
(311, 'MD'),                               -- Khellven (LD)
(312, 'VOL'), (312, 'MAT'),                -- Andreas Pereira (MC)
(313, 'PD'), (313, 'PE'),                  -- Mauricio (MAT)
(314, 'MC'),                               -- Marlon Freitas (VOL)
(315, 'MAT'), (315, 'VOL'),                -- Lucas Evangelista (MC)
(316, 'MC'),                               -- Emiliano Martínez (VOL)
(318, 'PE'),                               -- Vitor Roque (ATA)
(319, 'MAT'), (319, 'PE'),                 -- Jhon Arias (PD)
(320, 'ATA'), (320, 'PD'),                 -- Ramón Sosa (PE)
-- Athletico-PR
(323, 'ZAG'),                              -- Gastón Benavídez (LD)
(324, 'ME'), (324, 'ZAG'),                 -- Lucas Esquivel (LE)
(325, 'LE'),                               -- Arthur Dias (ZAG)
(328, 'VOL'),                              -- Juan Portilla (MC)
(329, 'MAT'),                              -- João Cruz (MC)
(330, 'MC'), (330, 'ATA'),                 -- Bruno Zapelli (MAT)
(331, 'PE'), (331, 'PD'),                  -- Dudu (MAT)
(332, 'VOL'), (332, 'MAT'),                -- Jádson (MC)
(333, 'PD'),                               -- Kevin Viveros (ATA)
(334, 'PE'), (334, 'ATA'),                 -- Kerwin Vargas (PD)
(335, 'PE'), (335, 'MAT'),                 -- Leozinho (PD)
-- Cruzeiro
(340, 'ME'),                               -- Gabriel Rojas (LE)
(343, 'LE'),                               -- Lucas Villalba (ZAG)
(344, 'PD'), (344, 'ATA'),                 -- Matheus Pereira (MAT)
(345, 'MAT'), (345, 'MD'),                 -- Gerson (MC)
(346, 'VOL'), (346, 'MAT'),                -- Matheus Henrique (MC)
(347, 'MC'),                               -- Lucas Romero (VOL)
(348, 'MC'),                               -- Zé Lucas (VOL)
(350, 'PD'),                               -- Luis Sinisterra (PE)
(351, 'PD'), (351, 'PE'),                  -- Luciano Rodríguez (ATA)
(352, 'PE'), (352, 'MD'),                  -- Gabriel Pec (PD)
-- Fluminense
(355, 'MD'), (355, 'LE'),                  -- Guga (LD)
(356, 'ME'),                               -- Guilherme Arana (LE)
(357, 'LE'),                               -- Juan Pablo Freytes (ZAG)
(360, 'MC'), (360, 'ZAG'),                 -- Martinelli (VOL)
(361, 'MAT'), (361, 'VOL'),                -- Hércules (MC)
(362, 'ATA'),                              -- Luciano Acosta (MAT)
(363, 'PE'), (363, 'PD'),                  -- Jefferson Savarino (MAT)
(364, 'MAT'), (364, 'VOL'),                -- Nonato (MC)
(366, 'PE'), (366, 'MAT'),                 -- Agustín Canobbio (PD)
(368, 'MD'), (368, 'PE'),                  -- Kevin Serna (PD)
-- Atlético-MG
(372, 'ME'),                               -- Renan Lodi (LE)
(373, 'LD'),                               -- Lyanco (ZAG)
(375, 'MD'), (375, 'PD'),                  -- Angelo Preciado (LD)
(376, 'MAT'), (376, 'VOL'),                -- Fred (MC)
(377, 'MD'), (377, 'ME'),                  -- Gustavo Scarpa (MAT)
(378, 'VOL'), (378, 'MAT'),                -- Victor Hugo (MC)
(379, 'MC'),                               -- Alexsander (VOL)
(380, 'MC'),                               -- Kevin Castaño (VOL)
(381, 'PE'), (381, 'PD'),                  -- Mateo Cassierra (ATA)
(382, 'PD'), (382, 'MAT'),                 -- Tomás Cuello (PE)
(383, 'PE'), (383, 'ATA'),                 -- Alan Minda (PD)
-- Bahia
(388, 'PE'), (388, 'ME'),                  -- Luciano Juba (LE)
(391, 'LD'),                               -- Marco Moreno (ZAG)
(392, 'VOL'), (392, 'MAT'),                -- Jean Lucas (MC)
(393, 'ZAG'),                              -- Nicolás Acevedo (VOL)
(394, 'MAT'), (394, 'VOL'),                -- Rodrigo Nestor (MC)
(395, 'MC'),                               -- Caio Alexandre (VOL)
(396, 'MC'),                               -- Erick (VOL)
(398, 'PD'),                               -- Erick Pulga (PE)
(399, 'PE'),                               -- Cristian Olivera (PD)
-- Botafogo
(403, 'LE'), (403, 'MD'),                  -- Vitinho (LD)
(404, 'ME'),                               -- Alex Telles (LE)
(406, 'LD'),                               -- Nahuel Ferraresi (ZAG)
(408, 'VOL'), (408, 'MAT'),                -- Danilo (MC)
(409, 'MD'), (409, 'MAT'),                 -- Cristian Medina (MC)
(410, 'MC'),                               -- Allan (VOL)
(411, 'ZAG'),                              -- Domingos Andrade (VOL)
(414, 'PE'), (414, 'ATA'),                 -- Júnior Santos (PD)
(415, 'MAT'),                              -- Hakim Ziyech (PD)
(416, 'MAT'), (416, 'PD'),                 -- Álvaro Montoro (PE)
-- Coritiba
(421, 'VOL'),                              -- Jacy (ZAG)
(423, 'ZAG'),                              -- Tinga (LD)
(424, 'MC'),                               -- Nicolás Fonseca (VOL)
(425, 'VOL'), (425, 'MAT'),                -- Sebastián Gómez (MC)
(426, 'MC'), (426, 'ZAG'),                 -- Richard (VOL)
(427, 'PD'), (427, 'MC'),                  -- Josué (MAT)
(428, 'ATA'), (428, 'PE'),                 -- Gustavo (MAT)
(429, 'PE'),                               -- Pedro Rocha (ATA)
(430, 'ATA'), (430, 'PD'),                 -- Breno Lopes (PE)
(431, 'PD'), (431, 'ATA'),                 -- Joaquín Lavega (PE)
(432, 'PE'), (432, 'MAT'),                 -- Lucas Ronier (PD)
-- Vitória
(436, 'ZAG'),                              -- Luan Cândido (LE)
(437, 'LD'),                               -- Emanuel Brítez (ZAG)
(438, 'LD'),                               -- Riccieli (ZAG)
(441, 'PD'), (441, 'PE'),                  -- Matheuzinho (MAT)
(442, 'MC'), (442, 'ATA'),                 -- Tomás Pochettino (MAT)
(443, 'MC'),                               -- Emmanuel Martínez (MAT)
(444, 'MC'),                               -- Baralhas (VOL)
(445, 'PE'),                               -- Renato Kayzer (ATA)
(446, 'PD'), (446, 'ATA'),                 -- Renê (PE)
(447, 'PE'), (447, 'MAT'),                 -- Erick (PD)
(448, 'ME'),                               -- Diego Tarzia (PE)
-- Mirassol
(451, 'MD'),                               -- Igor Formiga (LD)
(452, 'ME'),                               -- Reinaldo (LE)
(453, 'LE'),                               -- Willian Machado (ZAG)
(455, 'VOL'),                              -- Lucas Oliveira (ZAG)
(456, 'MAT'),                              -- Denilson (MC)
(457, 'MC'),                               -- Neto Moura (VOL)
(458, 'MC'), (458, 'ATA'),                 -- Eduardo (MAT)
(459, 'MAT'),                              -- Aldo Filho (MC)
(460, 'MC'), (460, 'ATA'),                 -- Shaylon (MAT)
(461, 'PD'),                               -- André Luis (ATA)
(462, 'PD'), (462, 'ME'),                  -- Alesson (PE)
(463, 'ATA'), (463, 'PE'),                 -- Negueba (PD)
(464, 'PE'), (464, 'MAT'),                 -- Edson Carioca (ATA)
-- Vasco da Gama
(467, 'MD'),                               -- Paulo Henrique (LD)
(468, 'ME'), (468, 'PE'),                  -- Cuiabano (LE)
(469, 'LE'),                               -- Robert Renan (ZAG)
(470, 'VOL'), (470, 'LD'),                 -- Carlos Cuesta (ZAG)
(472, 'ZAG'), (472, 'MC'),                 -- Santiago Sosa (VOL)
(473, 'ME'), (473, 'MD'),                  -- Alan Lescano (MAT)
(474, 'MC'),                               -- Cauan Barros (VOL)
(475, 'PE'), (475, 'PD'),                  -- Johan Rojas (MAT)
(476, 'MC'), (476, 'ZAG'),                 -- Thiago Mendes (VOL)
(477, 'PE'), (477, 'MAT'),                 -- Facundo Colidio (ATA)
(478, 'PD'),                               -- Andrés Gómez (PE)
(479, 'MAT'), (479, 'PE'),                 -- Nuno Moreira (PD)
-- Internacional
(484, 'ME'),                               -- Alexandro Bernabei (LE)
(488, 'MC'), (488, 'ATA'),                 -- Alan Patrick (MAT)
(489, 'MC'),                               -- Rodrigo Villagra (VOL)
(490, 'MC'),                               -- Ronaldo (VOL)
(491, 'MC'),                               -- Thiago Maia (VOL)
(492, 'MC'), (492, 'PD'),                  -- Calebe (MAT)
(494, 'PD'), (494, 'ME'),                  -- Johan Carbonero (PE)
(495, 'PD'), (495, 'MAT'),                 -- Vitinho (PE)
(496, 'PE'), (496, 'MAT'),                 -- Kayky (PD)
-- Grêmio
(504, 'VOL'),                              -- Juan Nardoni (MC)
(505, 'ZAG'), (505, 'MC'),                 -- Erick Noriega (VOL)
(506, 'MC'),                               -- Mathías Villasanti (VOL)
(507, 'MC'), (507, 'ZAG'),                 -- Danilo Barbosa (VOL)
(508, 'MC'),                               -- Filip Krovinovic (VOL)
(510, 'PD'), (510, 'ME'),                  -- Francis Amuzu (PE)
(511, 'PE'), (511, 'MAT'),                 -- Tetê (PD)
(512, 'PE'),                               -- Cristian Pavón (PD)
-- Remo
(520, 'ZAG'), (520, 'MC'),                 -- Leonel Picco (VOL)
(521, 'PE'), (521, 'PD'),                  -- Vitor Bueno (MAT)
(522, 'MC'),                               -- Zé Welison (VOL)
(523, 'MAT'), (523, 'VOL'),                -- Patrick (MC)
(524, 'MC'),                               -- David Braga (VOL)
(526, 'MD'), (526, 'ATA'),                 -- Antonio Galeano (PD)
(527, 'MD'),                               -- Yago Pikachu (PD)
(528, 'PD'), (528, 'ATA'),                 -- Jajá (PE)
-- Chapecoense
(537, 'MC'),                               -- Camilo (VOL)
(538, 'MAT'), (538, 'VOL'),                -- Yago Felipe (MC)
(539, 'PD'), (539, 'PE'),                  -- Robert Santos (MAT)
(540, 'MC'),                               -- Max (MAT)
(541, 'PE'),                               -- Franco Rossi (ATA)
(542, 'PD'), (542, 'MAT'),                 -- Dylan Borrero (PE)
(543, 'PE'), (543, 'MAT'),                 -- Marcinho (PD)
(544, 'ATA'), (544, 'PD'),                 -- Kevin Ramírez (PE)
-- Chelsea
(547, 'MD'),                               -- Reece James (LD)
(548, 'ZAG'),                              -- Jorrel Hato (LE)
(550, 'LE'),                               -- Levi Colwill (ZAG)
(551, 'LD'),                               -- Wesley Fofana (ZAG)
(552, 'MC'),                               -- Moisés Caicedo (VOL)
(553, 'PD'), (553, 'ATA'),                 -- Cole Palmer (MAT)
(554, 'PD'), (554, 'PE'),                  -- Morgan Rogers (MAT)
(555, 'MC'),                               -- Roméo Lavia (VOL)
(556, 'ME'),                               -- Valentín Barco (MC)
(557, 'PE'),                               -- João Pedro (ATA)
(558, 'MAT'), (558, 'MD'),                 -- Estêvão (PD)
(559, 'PE'), (559, 'MD'),                  -- Pedro Neto (PD)
(560, 'PD'),                               -- Jamie Gittens (PE)
-- Liverpool
(563, 'MD'), (563, 'PD'),                  -- Jeremie Frimpong (LD)
(564, 'ME'),                               -- Milos Kerkez (LE)
(567, 'LD'),                               -- Ronald Araújo (ZAG)
(568, 'MC'),                               -- Ryan Gravenberch (VOL)
(569, 'MAT'), (569, 'VOL'),                -- Alexis Mac Allister (MC)
(570, 'MC'),                               -- Dominik Szoboszlai (MAT)
(571, 'PE'), (571, 'PD'),                  -- Florian Wirtz (MAT)
(572, 'ZAG'), (572, 'MC'),                 -- Wataru Endo (VOL)
(575, 'PD'), (575, 'ATA'),                 -- Bradley Barcola (PE)
(576, 'ATA'), (576, 'PD'),                 -- Cody Gakpo (PE)
-- Manchester United
(579, 'LE'), (579, 'MD'),                  -- Diogo Dalot (LD)
(580, 'ZAG'), (580, 'ME'),                 -- Luke Shaw (LE)
(581, 'VOL'), (581, 'LE'),                 -- Lisandro Martínez (ZAG)
(584, 'MC'), (584, 'ATA'),                 -- Bruno Fernandes (MAT)
(585, 'VOL'), (585, 'MAT'),                -- Kobbie Mainoo (MC)
(586, 'MC'),                               -- Carlos Baleba (VOL)
(587, 'VOL'), (587, 'MAT'),                -- Youri Tielemans (MC)
(588, 'MC'),                               -- Andrey Santos (VOL)
(589, 'PE'),                               -- Matheus Cunha (ATA)
(591, 'ATA'),                              -- Bryan Mbeumo (PD)
(592, 'ATA'), (592, 'PD'),                 -- Marcus Rashford (PE)
-- Tottenham
(595, 'MD'),                               -- Pedro Porro (LD)
(596, 'ME'),                               -- Destiny Udogie (LE)
(597, 'LE'),                               -- Micky van de Ven (ZAG)
(600, 'MC'),                               -- Sandro Tonali (VOL)
(601, 'PE'), (601, 'PD'),                  -- Xavi Simons (MAT)
(602, 'MC'),                               -- James Maddison (MAT)
(603, 'MAT'), (603, 'VOL'),                -- Conor Gallagher (MC)
(604, 'MAT'), (604, 'VOL'),                -- Mateus Fernandes (MC)
(605, 'PE'),                               -- Omar Marmoush (ATA)
(606, 'MAT'), (606, 'PE'),                 -- Mohammed Kudus (PD)
(607, 'PD'), (607, 'MAT'),                 -- Sávio (PE)
-- Newcastle
(611, 'LE'), (611, 'MD'),                  -- Tino Livramento (LD)
(612, 'ME'),                               -- Lewis Hall (LE)
(613, 'VOL'),                              -- Malick Thiaw (ZAG)
(615, 'LE'),                               -- Dan Burn (ZAG)
(616, 'MAT'),                              -- Joelinton (MC)
(617, 'MC'),                               -- Nico González (VOL)
(618, 'MAT'), (618, 'ME'),                 -- Jacob Ramsey (MC)
(619, 'VOL'),                              -- Lewis Miley (MC)
(620, 'MAT'), (620, 'MD'),                 -- Joe Willock (MC)
(621, 'PE'), (621, 'PD'),                  -- Yoane Wissa (ATA)
(622, 'PE'), (622, 'ATA'),                 -- Anthony Elanga (PD)
(623, 'ME'), (623, 'MAT'),                 -- Harvey Barnes (PE)
(624, 'PE'), (624, 'PD'),                  -- Matias Fernandez-Pardo (ATA)
-- Brighton
(628, 'LD'),                               -- Ferdi Kadıoğlu (LE)
(631, 'LE'), (631, 'VOL'),                 -- Pascal Struijk (ZAG)
(632, 'VOL'), (632, 'MAT'),                -- Yasin Ayari (MC)
(633, 'MAT'), (633, 'MD'),                 -- Diego Gómez (MC)
(634, 'MAT'), (634, 'VOL'),                -- Pascal Groß (MC)
(636, 'MAT'), (636, 'VOL'),                -- Matt O'Riley (MC)
(637, 'PD'),                               -- Georginio Rutter (ATA)
(638, 'PE'), (638, 'MD'),                  -- Yankuba Minteh (PD)
(639, 'ME'),                               -- Kaoru Mitoma (PE)
(640, 'MAT'),                              -- Charalampos Kostoulas (ATA)
-- Brentford
(643, 'LE'), (643, 'MD'),                  -- Michael Kayode (LD)
(644, 'PE'), (644, 'ME'),                  -- Keane Lewis-Potter (LE)
(646, 'LD'),                               -- Sepp van den Berg (ZAG)
(647, 'LD'), (647, 'LE'),                  -- Kristoffer Ajer (ZAG)
(648, 'PE'), (648, 'MC'),                  -- Mikkel Damsgaard (MAT)
(649, 'MAT'),                              -- Mamadou Sangaré (MC)
(650, 'MC'),                               -- Vitaly Janelt (VOL)
(652, 'MAT'), (652, 'VOL'),                -- Yegor Yarmolyuk (MC)
(654, 'PD'), (654, 'ATA'),                 -- Kevin Schade (PE)
(655, 'PE'), (655, 'ATA'),                 -- Dango Ouattara (PD)
(656, 'PD'), (656, 'ME'),                  -- Jaidon Anthony (PE)
-- Aston Villa
(659, 'MD'),                               -- Matty Cash (LD)
(660, 'ME'),                               -- Ian Maatsen (LE)
(662, 'LD'), (662, 'LE'),                  -- Victor Lindelöf (ZAG)
(663, 'LD'),                               -- Taylor Harwood-Bellis (ZAG)
(664, 'ZAG'), (664, 'MC'),                 -- Boubacar Kamara (VOL)
(665, 'MC'),                               -- Amadou Onana (VOL)
(666, 'VOL'),                              -- João Gomes (MC)
(667, 'MAT'), (667, 'VOL'),                -- Leon Goretzka (MC)
(668, 'MC'), (668, 'ATA'),                 -- Johan Manzambi (MAT)
(669, 'PD'), (669, 'PE'),                  -- Nicolas Jackson (ATA)
(670, 'MAT'), (670, 'MC'),                 -- John McGinn (MD)
(671, 'MAT'), (671, 'PD'),                 -- Alejandro Garnacho (PE)
-- Bournemouth
(675, 'PD'),                               -- Juanlu Sánchez (LD)
(676, 'ME'),                               -- Adrien Truffert (LE)
(678, 'LD'),                               -- James Hill (ZAG)
(679, 'LD'), (679, 'LE'),                  -- Bafodé Diakité (ZAG)
(681, 'MAT'), (681, 'MD'),                 -- Alex Scott (MC)
(682, 'PE'), (682, 'PD'),                  -- Marcus Tavernier (MAT)
(683, 'PE'), (683, 'PD'),                  -- Justin Kluivert (MAT)
(684, 'VOL'), (684, 'MD'),                 -- Ryan Christie (MC)
(686, 'PE'), (686, 'MAT'),                 -- Junior Kroupi (ATA)
(687, 'ATA'), (687, 'PE'),                 -- Rayan (PD)
(688, 'PD'), (688, 'ATA'),                 -- Amine Adli (PE)
-- Crystal Palace
(691, 'ZAG'), (691, 'MD'),                 -- Óscar Mingueza (LD)
(692, 'ME'),                               -- Tyrick Mitchell (LE)
(693, 'LD'),                               -- Chris Richards (ZAG)
(694, 'LD'),                               -- Axel Disasi (ZAG)
(695, 'VOL'),                              -- Jaydee Canvot (ZAG)
(696, 'MC'),                               -- Adam Wharton (VOL)
(697, 'MAT'),                              -- Daichi Kamada (MC)
(698, 'VOL'), (698, 'MAT'),                -- Quinten Timber (MC)
(699, 'MC'), (699, 'ZAG'),                 -- Jefferson Lerma (VOL)
(700, 'ZAG'),                              -- Cheick Doucouré (VOL)
(703, 'ATA'), (703, 'PE'),                 -- Ismaïla Sarr (PD)
(704, 'PD'), (704, 'ATA'),                 -- Yéremy Pino (PE)
-- Nottingham Forest
(707, 'MD'), (707, 'ZAG'),                 -- Daniel Muñoz (LD)
(708, 'LD'),                               -- Neco Williams (LE)
(710, 'LD'),                               -- Nikola Milenković (ZAG)
(712, 'MC'), (712, 'PD'),                  -- Morgan Gibbs-White (MAT)
(713, 'MAT'), (713, 'VOL'),                -- Xaver Schlager (MC)
(714, 'MC'), (714, 'ZAG'),                 -- Ibrahim Sangaré (VOL)
(715, 'VOL'),                              -- Nicolás Domínguez (MC)
(716, 'MC'), (716, 'PD'),                  -- James McAtee (MAT)
(718, 'MD'), (718, 'PE'),                  -- Dan Ndoye (PD)
(719, 'PD'), (719, 'MAT'),                 -- Callum Hudson-Odoi (PE)
-- Sunderland
(723, 'ZAG'), (723, 'MD'),                 -- Nordi Mukiele (LD)
(724, 'ME'), (724, 'ZAG'),                 -- Reinildo Mandava (LE)
(727, 'LE'),                               -- Omar Alderete (ZAG)
(728, 'MC'),                               -- Granit Xhaka (VOL)
(729, 'MAT'), (729, 'VOL'),                -- Habib Diarra (MC)
(730, 'MAT'), (730, 'ME'),                 -- Enzo Le Fée (MC)
(731, 'VOL'),                              -- Noah Sadiki (MC)
(732, 'MC'), (732, 'MD'),                  -- Chris Rigg (MAT)
(734, 'PD'), (734, 'PE'),                  -- Wilson Isidor (ATA)
(735, 'PD'), (735, 'ME'),                  -- Malick Fofana (PE)
(736, 'PE'), (736, 'MAT'),                 -- Chemsdine Talbi (PD)
-- Leeds United
(739, 'MD'),                               -- Jayden Bogle (LD)
(740, 'ME'), (740, 'PE'),                  -- Gabriel Gudmundsson (LE)
(741, 'VOL'),                              -- Jaka Bijol (ZAG)
(744, 'ZAG'),                              -- Ethan Ampadu (VOL)
(745, 'MC'),                               -- Anton Stach (VOL)
(746, 'VOL'), (746, 'MAT'),                -- Ao Tanaka (MC)
(747, 'MAT'), (747, 'VOL'),                -- Sean Longstaff (MC)
(748, 'ATA'), (748, 'PD'),                 -- Brenden Aaronson (MAT)
(749, 'PE'),                               -- Dominic Calvert-Lewin (ATA)
(750, 'PE'), (750, 'MAT'),                 -- Harry Wilson (PD)
(751, 'PD'), (751, 'ATA'),                 -- Noah Okafor (PE)
(752, 'PE'), (752, 'MD'),                  -- Daniel James (PD)
-- Everton
(755, 'ZAG'),                              -- Jake O'Brien (LD)
(756, 'ZAG'), (756, 'ME'),                 -- Vitaliy Mykolenko (LE)
(757, 'LE'),                               -- Jarrad Branthwaite (ZAG)
(760, 'MC'),                               -- James Garner (VOL)
(761, 'MC'),                               -- Kiernan Dewsbury-Hall (MAT)
(762, 'MC'),                               -- Christian Nørgaard (VOL)
(763, 'MC'),                               -- Hayden Hackney (VOL)
(764, 'MAT'), (764, 'MD'),                 -- Charly Alcaraz (MC)
(766, 'MAT'), (766, 'ME'),                 -- Jack Grealish (PE)
(767, 'PE'),                               -- Brennan Johnson (PD)
(768, 'MAT'), (768, 'ATA'),                -- Tyler Dibling (PD)
-- Fulham
(771, 'MD'), (771, 'LE'),                  -- Timothy Castagne (LD)
(772, 'ME'),                               -- Antonee Robinson (LE)
(774, 'LE'),                               -- Calvin Bassey (ZAG)
(775, 'VOL'),                              -- David Affengruber (ZAG)
(776, 'MC'),                               -- Sander Berge (VOL)
(778, 'VOL'),                              -- Hugo Larsson (MC)
(779, 'MC'), (779, 'ME'),                  -- Emile Smith Rowe (MAT)
(780, 'ZAG'),                              -- Shea Charles (VOL)
(781, 'PE'), (781, 'PD'),                  -- Gonzalo García (ATA)
(783, 'MAT'), (783, 'PE'),                 -- Oscar Bobb (PD)
(784, 'PD'), (784, 'ATA'),                 -- Kevin (PE)
-- Ipswich Town
(787, 'MD'), (787, 'LE'),                  -- Abdoul Ouattara (LD)
(788, 'ME'),                               -- Leif Davis (LE)
(789, 'LD'),                               -- Dara O'Shea (ZAG)
(790, 'LE'),                               -- Jacob Greaves (ZAG)
(792, 'VOL'), (792, 'MAT'),                -- Exequiel Palacios (MC)
(794, 'PE'), (794, 'ATA'),                 -- Julio Enciso (MAT)
(795, 'MC'),                               -- Azor Matusiwa (VOL)
(796, 'MAT'), (796, 'MD'),                 -- Marcelino Núñez (MC)
(797, 'MAT'),                              -- Zian Flemming (ATA)
(798, 'MD'), (798, 'PE'),                  -- Abdul Fatawu (PD)
(799, 'PD'),                               -- Jaden Philogene (PE)
(800, 'PD'),                               -- Jack Clarke (PE)
-- Coventry City
(803, 'MD'),                               -- Milan van Ewijk (LD)
(804, 'ME'),                               -- Jay Dasilva (LE)
(808, 'VOL'), (808, 'ME'),                 -- Gustavo Hamer (MC)
(809, 'MC'), (809, 'ME'),                  -- Jack Rudoni (MAT)
(810, 'VOL'), (810, 'MAT'),                -- Victor Torp (MC)
(811, 'MC'),                               -- Matt Grimes (VOL)
(812, 'VOL'),                              -- Caleb Yirenkyi (MC)
(813, 'PE'),                               -- Haji Wright (ATA)
(815, 'MD'), (815, 'ATA'),                 -- Loum Tchaouna (PD)
(816, 'PD'), (816, 'ATA'),                 -- Ephron Mason-Clark (PE)
-- Hull City
(819, 'MD'),                               -- Brooke Norton-Cuffy (LD)
(820, 'ME'), (820, 'PE'),                  -- Ryan Giles (LE)
(822, 'LE'),                               -- Nobel Mendy (ZAG)
(823, 'VOL'),                              -- Semi Ajayi (ZAG)
(824, 'VOL'),                              -- Hidemasa Morita (MC)
(825, 'MC'),                               -- Regan Slater (VOL)
(826, 'VOL'),                              -- Tim Iroegbunam (MC)
(827, 'MC'),                               -- Lucas Gourna-Douath (VOL)
(828, 'MAT'), (828, 'VOL'),                -- Christos Mouzakitis (MC)
(830, 'PE'), (830, 'MD'),                  -- Mohamed Belloumi (PD)
(831, 'ATA'), (831, 'PE'),                 -- Mohamed-Ali Cho (PD)
(832, 'PD'), (832, 'ATA'),                 -- Sorba Thomas (PE)
-- Atlético de Madrid
(835, 'MD'),                               -- Marcos Llorente (LD)
(838, 'LE'),                               -- Dávid Hancko (ZAG)
(840, 'MC'),                               -- Morten Hjulmand (VOL)
(841, 'MAT'), (841, 'VOL'),                -- Pablo Barrios (MC)
(842, 'VOL'),                              -- Koke (MC)
(843, 'VOL'),                              -- Johnny Cardoso (MC)
(844, 'PE'), (844, 'PD'),                  -- Kang-in Lee (MAT)
(845, 'PD'), (845, 'PE'),                  -- Julián Alvarez (ATA)
(846, 'ATA'), (846, 'PD'),                 -- Ademola Lookman (PE)
(847, 'MAT'), (847, 'PD'),                 -- Álex Baena (PE)
-- Villarreal
(851, 'ZAG'),                              -- Santiago Mouriño (LD)
(852, 'PE'),                               -- Carlos Romero (LE)
(853, 'LE'), (853, 'VOL'),                 -- Renato Veiga (ZAG)
(854, 'LD'),                               -- Juan Foyth (ZAG)
(857, 'MAT'), (857, 'VOL'),                -- Santi Comesaña (MC)
(860, 'PE'),                               -- Georges Mikautadze (ATA)
(861, 'MAT'), (861, 'PD'),                 -- Alberto Moleiro (PE)
(862, 'ATA'),                              -- Nicolas Pépé (PD)
(863, 'PD'),                               -- Gerard Moreno (ATA)
(864, 'PE'),                               -- Tajon Buchanan (PD)
-- Real Sociedad
(867, 'LE'),                               -- Jon Aramburu (LD)
(868, 'ME'), (868, 'PE'),                  -- Sergio Gómez (LE)
(869, 'VOL'),                              -- Igor Zubeldia (ZAG)
(872, 'MAT'),                              -- Luka Sucic (MC)
(873, 'MD'), (873, 'MAT'),                 -- Carlos Soler (MC)
(874, 'VOL'),                              -- Yangel Herrera (MC)
(875, 'VOL'),                              -- Beñat Turrientes (MC)
(876, 'MC'), (876, 'ZAG'),                 -- Jon Gorrotxategi (VOL)
(877, 'PE'), (877, 'PD'),                  -- Mikel Oyarzabal (ATA)
(878, 'MAT'), (878, 'PE'),                 -- Takefusa Kubo (PD)
(879, 'PD'),                               -- Ander Barrenetxea (PE)
-- Real Betis
(884, 'ME'),                               -- Junior Firpo (LE)
(886, 'VOL'),                              -- Diego Llorente (ZAG)
(887, 'LE'),                               -- Valentín Gómez (ZAG)
(888, 'MC'), (888, 'PE'),                  -- Isco (MAT)
(889, 'MC'),                               -- Giovani Lo Celso (MAT)
(890, 'MAT'),                              -- Pablo Fornals (MC)
(891, 'MAT'),                              -- Dani Ceballos (MC)
(892, 'MC'),                               -- Marc Roca (VOL)
(893, 'PE'),                               -- Antony (PD)
(894, 'PD'),                               -- Abde Ezzalzouli (PE)
(896, 'PD'), (896, 'PE'),                  -- Troy Parrott (ATA)
-- Athletic Bilbao
(903, 'LD'),                               -- Aitor Paredes (ZAG)
(904, 'MC'),                               -- Oihan Sancet (MAT)
(905, 'MAT'),                              -- Mikel Jauregizar (MC)
(906, 'MAT'), (906, 'VOL'),                -- Iñigo Ruiz de Galarreta (MC)
(908, 'MC'),                               -- Peio Canales (MAT)
(909, 'PD'),                               -- Nico Williams (PE)
(910, 'PD'),                               -- Iñaki Williams (ATA)
(912, 'PD'), (912, 'MAT'),                 -- Álex Berenguer (PE)
-- Celta de Vigo
(915, 'LE'), (915, 'ZAG'),                 -- Sergio Carreira (LD)
(916, 'PE'),                               -- Javi Galán (LE)
(917, 'LD'),                               -- Javi Rodríguez (ZAG)
(919, 'LE'),                               -- Marcos Alonso (ZAG)
(920, 'VOL'), (920, 'MAT'),                -- Ilaix Moriba (MC)
(922, 'MAT'),                              -- Aleix Febas (MC)
(923, 'PD'),                               -- Iago Aspas (ATA)
(925, 'MAT'), (925, 'PD'),                 -- Williot Swedberg (PE)
(926, 'ATA'), (926, 'PE'),                 -- Ferran Jutglà (PD)
(927, 'PD'), (927, 'ME'),                  -- Hugo Álvarez (PE)
(928, 'PD'),                               -- Couhaib Driouech (PE)
-- Sevilla
(931, 'ZAG'),                              -- José Ángel Carmona (LD)
(933, 'LE'),                               -- Kike Salas (ZAG)
(934, 'VOL'),                              -- Marcão (ZAG)
(937, 'MC'),                               -- Lucien Agoumé (VOL)
(939, 'MAT'),                              -- Jon Guridi (MC)
(940, 'PD'), (940, 'MAT'),                 -- Rubén Vargas (PE)
(941, 'PD'), (941, 'ATA'),                 -- Chidera Ejuke (PE)
(943, 'PE'),                               -- Isaac Romero (ATA)
(944, 'PD'), (944, 'MAT'),                 -- Félix Correia (PE)
-- Valencia
(947, 'ZAG'), (947, 'MD'),                 -- Arnau Martínez (LD)
(950, 'VOL'),                              -- Mouctar Diakhaby (ZAG)
(951, 'LE'),                               -- Justin de Haas (ZAG)
(952, 'MAT'),                              -- Javi Guerra (MC)
(953, 'MC'), (953, 'PD'),                  -- Harvey Elliott (MAT)
(954, 'MC'), (954, 'ZAG'),                 -- Pepelu (VOL)
(955, 'MC'),                               -- Guido Rodríguez (VOL)
(956, 'ME'), (956, 'MAT'),                 -- Filip Ugrinic (MC)
(957, 'PD'), (957, 'PE'),                  -- Hugo Duro (ATA)
(958, 'PE'), (958, 'ATA'),                 -- Diego López (PD)
(959, 'ATA'), (959, 'PD'),                 -- Arnaut Danjuma (PE)
(960, 'PE'),                               -- Luis Rioja (PD)
-- Espanyol
(963, 'LE'), (963, 'ZAG'),                 -- Omar El Hilali (LD)
(965, 'LE'),                               -- Leandro Cabrera (ZAG)
(966, 'VOL'),                              -- Clemens Riedel (ZAG)
(967, 'VOL'), (967, 'LD'),                 -- Vanja Drkusic (ZAG)
(968, 'MAT'), (968, 'VOL'),                -- Edu Expósito (MC)
(969, 'ZAG'), (969, 'MC'),                 -- Urko González de Zárate (VOL)
(972, 'PE'), (972, 'PD'),                  -- Roberto Fernández (ATA)
(973, 'ATA'), (973, 'PD'),                 -- Javi Puado (PE)
(974, 'PD'), (974, 'MAT'),                 -- Bryan Zaragoza (PE)
(975, 'PE'), (975, 'ATA'),                 -- Tyrhys Dolan (PD)
-- Deportivo La Coruña
(979, 'PD'),                               -- Adrià Altimira (LD)
(984, 'MC'),                               -- Marc Casadó (VOL)
(985, 'MC'),                               -- Lorenzo Amatucci (VOL)
(986, 'MC'), (986, 'PD'),                  -- Mario Soriano (MAT)
(987, 'MAT'),                              -- Riki Rodríguez (MC)
(988, 'PD'), (988, 'MAT'),                 -- Yeremay Hernández (PE)
(989, 'PD'), (989, 'PE'),                  -- Pierre-Emerick Aubameyang (ATA)
(990, 'ATA'), (990, 'PE'),                 -- Adama Traoré (PD)
(991, 'PE'),                               -- David Mella (PD)
(992, 'MAT'), (992, 'PD'),                 -- Zakaria Eddahchouri (ATA)
-- Racing Santander
(995, 'ZAG'),                              -- Álvaro Mantilla (LD)
(996, 'ME'),                               -- Aarón Martín (LE)
(997, 'LE'),                               -- Jeanuël Belocian (ZAG)
(1000, 'PD'), (1000, 'MC'),                -- Sergio Canales (MAT)
(1001, 'MC'), (1001, 'ATA'),               -- André Almeida (MAT)
(1002, 'MC'),                              -- Matteo Prati (VOL)
(1003, 'MAT'),                             -- Iván Martín (MC)
(1004, 'ATA'), (1004, 'PE'),               -- Andrés Martín (PD)
(1005, 'ATA'), (1005, 'PD'),               -- Iñigo Vicente (PE)
(1006, 'PD'), (1006, 'PE'),                -- Yassir Zabiri (ATA)
(1007, 'PE'), (1007, 'ATA'),               -- Pablo García (PD)
-- Rayo Vallecano
(1011, 'PD'),                              -- Andrei Rațiu (LD)
(1012, 'PE'),                              -- Adrià Pedrosa (LE)
(1016, 'PE'), (1016, 'PD'),                -- Isi Palazón (MAT)
(1018, 'MAT'),                             -- Unai López (MC)
(1019, 'VOL'),                             -- Óscar Valentín (MC)
(1020, 'PE'), (1020, 'ATA'),               -- Jorge de Frutos (PD)
(1022, 'PD'),                              -- Álvaro García (PE)
(1023, 'PD'),                              -- Alemão (ATA)
(1024, 'PE'),                              -- Fran Pérez (PD)
-- Levante
(1027, 'LE'), (1027, 'MD'),                -- Jeremy Toljan (LD)
(1028, 'ME'),                              -- Manu Sánchez (LE)
(1029, 'LD'),                              -- Aïssa Mandi (ZAG)
(1030, 'LD'),                              -- Adrián Dela (ZAG)
(1031, 'LD'),                              -- Axel Tape (ZAG)
(1032, 'VOL'), (1032, 'MAT'),              -- Enzo Bardeli (MC)
(1033, 'VOL'),                             -- Jon Ander Olasagasti (MC)
(1034, 'MC'), (1034, 'ZAG'),               -- Oriol Rey (VOL)
(1036, 'PD'), (1036, 'PE'),                -- Iván Romero (ATA)
(1038, 'PE'),                              -- Petar Ratkov (ATA)
(1039, 'PD'), (1039, 'ATA'),               -- Roger Brugué (PE)
(1040, 'PD'), (1040, 'MAT'),               -- Thiago Fernández (PE)
-- Getafe
(1045, 'LD'), (1045, 'VOL'),               -- Dakonam Djené (ZAG)
(1047, 'LE'),                              -- Zaid Romero (ZAG)
(1048, 'MC'),                              -- Orel Mangala (VOL)
(1049, 'MC'),                              -- Mario Martín (VOL)
(1050, 'ZAG'), (1050, 'MC'),               -- Nemanja Gudelj (VOL)
(1051, 'MAT'),                             -- Ramón Terrats (MC)
(1055, 'PE'), (1055, 'MAT'),               -- Christantus Uche (ATA)
(1056, 'PD'), (1056, 'ATA'),               -- Juanmi (PE)
-- Osasuna
(1060, 'PE'),                              -- Abel Bretones (LE)
(1061, 'LD'),                              -- Enzo Boyomo (ZAG)
(1064, 'MD'),                              -- Jon Moncayola (MC)
(1065, 'MC'), (1065, 'PE'),                -- Aimar Oroz (MAT)
(1066, 'MC'),                              -- Lucas Torró (VOL)
(1067, 'MC'), (1067, 'PE'),                -- Moi Gómez (MAT)
(1069, 'PE'),                              -- Romain Del Castillo (PD)
(1070, 'PE'), (1070, 'MAT'),               -- Rubén García (PD)
(1071, 'PD'),                              -- Raúl Moro (PE)
-- Alavés
(1075, 'ZAG'),                             -- Nahuel Tenaglia (LD)
(1080, 'MC'),                              -- Antonio Blanco (VOL)
(1081, 'VOL'),                             -- Ander Guevara (MC)
(1082, 'MAT'),                             -- Carles Aleñá (MC)
(1084, 'PE'), (1084, 'MC'),                -- Denis Suárez (MAT)
(1086, 'PE'),                              -- Lucas Boyé (ATA)
(1087, 'PD'), (1087, 'ATA'),               -- Abde Rebbach (PE)
-- Elche
(1091, 'PD'),                              -- Rubén Sánchez (LD)
(1095, 'LD'), (1095, 'VOL'),               -- Bambo Diaby (ZAG)
(1096, 'PE'), (1096, 'PD'),                -- Thomas Lemar (MAT)
(1097, 'PD'), (1097, 'MD'),                -- Facundo Buonanotte (MAT)
(1098, 'MC'),                              -- Marc Aguado (VOL)
(1100, 'MAT'),                             -- Martim Neto (MC)
(1102, 'PE'), (1102, 'PD'),                -- Ezequiel Ponce (ATA)
(1104, 'PE'), (1104, 'MAT'),               -- Grady Diangana (PD)
-- Málaga
(1107, 'PD'),                              -- Carlos Puga (LD)
(1108, 'PE'), (1108, 'LD'),                -- Adam Aznou (LE)
(1110, 'VOL'),                             -- Einar Galilea (ZAG)
(1112, 'MC'),                              -- Jens Cajuste (VOL)
(1113, 'MAT'),                             -- Pablo Martínez (MC)
(1114, 'MC'),                              -- Dani Lorenzo (MAT)
(1115, 'VOL'),                             -- Izan Merino (MC)
(1116, 'ATA'), (1116, 'PE'),               -- David Larrubia (PD)
(1118, 'PD'), (1118, 'ATA'),               -- Joaquín Muñoz (PE)
(1119, 'PD'), (1119, 'ATA'),               -- Julen Lobete (PE)
(1120, 'PD'), (1120, 'MAT'),               -- Juan Cruz (PE)
-- Juventus
(1123, 'MD'), (1123, 'ZAG'),               -- Zeki Çelik (LD)
(1124, 'LD'), (1124, 'ME'),                -- Andrea Cambiaso (LE)
(1126, 'LD'),                              -- Pierre Kalulu (ZAG)
(1127, 'LE'),                              -- Lloyd Kelly (ZAG)
(1128, 'VOL'),                             -- Khéphren Thuram (MC)
(1129, 'MC'),                              -- Manuel Locatelli (VOL)
(1130, 'ZAG'),                             -- Teun Koopmeiners (VOL)
(1131, 'MD'), (1131, 'MAT'),               -- Weston McKennie (MC)
(1132, 'VOL'),                             -- Pape Matar Sarr (MC)
(1133, 'ATA'), (1133, 'PD'),               -- Kenan Yıldız (PE)
(1134, 'MAT'),                             -- Nick Woltemade (ATA)
(1135, 'PE'), (1135, 'ATA'),               -- Francisco Conceição (PD)
(1136, 'PD'), (1136, 'PE'),                -- Randal Kolo Muani (ATA)
-- Como
(1139, 'MD'),                              -- Yan Couto (LD)
(1141, 'VOL'), (1141, 'LD'),               -- Trevoh Chalobah (ZAG)
(1143, 'VOL'),                             -- Marc Oliver Kempf (ZAG)
(1144, 'PD'), (1144, 'ATA'),               -- Nico Paz (MAT)
(1145, 'MC'), (1145, 'PE'),                -- Martin Baturina (MAT)
(1146, 'MC'),                              -- Máximo Perrone (VOL)
(1147, 'MAT'), (1147, 'VOL'),              -- Lucas Da Cunha (MC)
(1148, 'MC'),                              -- Samuele Ricci (VOL)
(1149, 'PE'), (1149, 'PD'),                -- Moise Kean (ATA)
(1150, 'PD'), (1150, 'ATA'),               -- Assane Diao (PE)
(1151, 'PD'),                              -- Jesús Rodríguez (PE)
-- Napoli
(1155, 'MD'), (1155, 'ZAG'),               -- Giovanni Di Lorenzo (LD)
(1156, 'ME'), (1156, 'ZAG'),               -- Mathías Olivera (LE)
(1157, 'LE'),                              -- Alessandro Buongiorno (ZAG)
(1160, 'MAT'), (1160, 'VOL'),              -- Scott McTominay (MC)
(1161, 'MC'),                              -- Kevin De Bruyne (MAT)
(1162, 'MC'),                              -- Stanislav Lobotka (VOL)
(1163, 'VOL'),                             -- Frank Anguissa (MC)
(1164, 'MC'),                              -- Billy Gilmour (VOL)
(1166, 'PE'), (1166, 'MAT'),               -- David Neres (PD)
(1167, 'PD'), (1167, 'ATA'),               -- Noa Lang (PE)
(1168, 'ATA'), (1168, 'MD'),               -- Matteo Politano (PD)
-- Atalanta
(1171, 'MD'),                              -- Raoul Bellanova (LD)
(1172, 'ME'), (1172, 'ZAG'),               -- Lorenzo Bernasconi (LE)
(1173, 'VOL'),                             -- Giorgio Scalvini (ZAG)
(1175, 'LD'),                              -- Odilon Kossounou (ZAG)
(1176, 'ATA'), (1176, 'PD'),               -- Charles De Ketelaere (MAT)
(1177, 'VOL'), (1177, 'MAT'),              -- Éderson (MC)
(1178, 'VOL'),                             -- Franck Kessié (MC)
(1179, 'MAT'), (1179, 'VOL'),              -- Mario Pašalić (MC)
(1180, 'MC'),                              -- Lazar Samardžić (MAT)
(1183, 'PE'),                              -- Giacomo Raspadori (ATA)
(1184, 'MAT'), (1184, 'MD'),               -- Nicola Zalewski (ME)
-- Roma
(1187, 'MD'),                              -- Wesley (LD)
(1188, 'MD'),                              -- Nahuel Molina (LD)
(1190, 'VOL'),                             -- Gianluca Mancini (ZAG)
(1191, 'LE'),                              -- Mario Hermoso (ZAG)
(1192, 'VOL'), (1192, 'MAT'),              -- Manu Koné (MC)
(1193, 'MC'), (1193, 'ZAG'),               -- Bryan Cristante (VOL)
(1194, 'MC'),                              -- Lorenzo Pellegrini (MAT)
(1195, 'MAT'), (1195, 'VOL'),              -- Niccolò Pisilli (MC)
(1196, 'MC'), (1196, 'ZAG'),               -- Marten de Roon (VOL)
(1197, 'PD'),                              -- Paulo Dybala (ATA)
(1198, 'PD'), (1198, 'PE'),                -- Donyell Malen (ATA)
(1199, 'MAT'), (1199, 'ATA'),              -- Matías Soulé (PD)
(1200, 'PE'), (1200, 'PD'),                -- Santiago Castro (ATA)
-- Fiorentina
(1203, 'MD'),                              -- Dodô (LD)
(1204, 'ME'), (1204, 'LD'),                -- Fabiano Parisi (LE)
(1205, 'LD'),                              -- Radu Drăgușin (ZAG)
(1207, 'LE'),                              -- Luca Ranieri (ZAG)
(1208, 'MAT'), (1208, 'VOL'),              -- Nicolò Fagioli (MC)
(1209, 'MAT'), (1209, 'MD'),               -- Arthur Atta (MC)
(1210, 'MAT'), (1210, 'VOL'),              -- Cher Ndour (MC)
(1211, 'VOL'), (1211, 'MAT'),              -- Marco Brescianini (MC)
(1212, 'MAT'), (1212, 'PD'),               -- Pedro Gonçalves (PE)
(1213, 'MAT'),                             -- Franco Mastantuono (PD)
(1215, 'PE'), (1215, 'ATA'),               -- Wilfried Gnonto (PD)
-- Lazio
(1219, 'LE'), (1219, 'MD'),                -- Adam Marusic (LD)
(1220, 'LD'), (1220, 'ME'),                -- Nuno Tavares (LE)
(1224, 'MC'),                              -- Nicolò Rovella (VOL)
(1225, 'MAT'),                             -- Davide Frattesi (MC)
(1226, 'VOL'), (1226, 'MAT'),              -- Kenneth Taylor (MC)
(1227, 'MC'),                              -- Danilo Cataldi (VOL)
(1228, 'MAT'),                             -- Fisayo Dele-Bashiru (MC)
(1229, 'MAT'), (1229, 'ATA'),              -- Mattia Zaccagni (PE)
(1230, 'PE'), (1230, 'ATA'),               -- Gustav Isaksen (PD)
(1231, 'PE'), (1231, 'MAT'),               -- Albert Gudmundsson (ATA)
-- Bologna
(1235, 'MD'), (1235, 'LE'),                -- Emil Holm (LD)
(1236, 'ME'),                              -- Juan Miranda (LE)
(1237, 'LE'),                              -- Arthur Theate (ZAG)
(1238, 'LE'), (1238, 'LD'),                -- Torbjørn Heggem (ZAG)
(1240, 'MAT'), (1240, 'VOL'),              -- Lewis Ferguson (MC)
(1241, 'PD'), (1241, 'ATA'),               -- Jens Odgaard (MAT)
(1242, 'VOL'), (1242, 'MAT'),              -- Tommaso Pobega (MC)
(1243, 'MC'),                              -- Nikola Moro (VOL)
(1244, 'MD'), (1244, 'PE'),                -- Riccardo Orsolini (PD)
(1247, 'ATA'), (1247, 'PD'),               -- Nicolò Cambiaghi (PE)
(1248, 'PE'), (1248, 'MAT'),               -- Federico Bernardeschi (PD)
-- Sassuolo
(1251, 'ZAG'),                             -- Sebastian Walukiewicz (LD)
(1252, 'ME'),                              -- Josh Doig (LE)
(1253, 'VOL'),                             -- Jay Idzes (ZAG)
(1255, 'LE'),                              -- Fali Candé (ZAG)
(1256, 'VOL'), (1256, 'MAT'),              -- Ismaël Koné (MC)
(1257, 'MAT'),                             -- Kristian Thorstvedt (MC)
(1258, 'MC'),                              -- Daniel Boloca (VOL)
(1259, 'MC'),                              -- Luca Lipani (VOL)
(1260, 'ATA'),                             -- Domenico Berardi (PD)
(1261, 'PD'), (1261, 'ATA'),               -- Armand Laurienté (PE)
(1262, 'MAT'),                             -- Sebastiano Esposito (ATA)
(1263, 'MAT'),                             -- Cristian Volpato (PD)
(1264, 'PD'), (1264, 'PE'),                -- Kieron Bowie (ATA)
-- Torino
(1267, 'MD'),                              -- Rafik Belghali (LD)
(1268, 'ZAG'), (1268, 'ME'),               -- Ricardo Rodríguez (LE)
(1269, 'LD'),                              -- Saúl Coco (ZAG)
(1270, 'LD'),                              -- Ardian Ismajli (ZAG)
(1272, 'MC'), (1272, 'ATA'),               -- Nikola Vlašić (MAT)
(1273, 'MC'),                              -- Rolando Mandragora (VOL)
(1274, 'MAT'), (1274, 'VOL'),              -- Cesare Casadei (MC)
(1275, 'MAT'),                             -- Gvidas Gineitis (MC)
(1276, 'MC'),                              -- Emirhan İlkhan (VOL)
(1278, 'PE'), (1278, 'PD'),                -- Ché Adams (ATA)
(1280, 'PE'), (1280, 'ATA'),               -- Zakaria Aboukhlal (PD)
-- Genoa
(1283, 'MD'), (1283, 'LE'),                -- Cody Drameh (LD)
(1284, 'ME'),                              -- Mario Mitaj (LE)
(1285, 'LE'),                              -- Johan Vásquez (ZAG)
(1288, 'MC'),                              -- Morten Frendrup (VOL)
(1289, 'VOL'),                             -- Djibril Sow (MC)
(1290, 'ATA'), (1290, 'PD'),               -- Tommaso Baldanzi (MAT)
(1291, 'MAT'),                             -- Hamed Traoré (MC)
(1292, 'MD'), (1292, 'ME'),                -- Mikael Egill Ellertsson (MC)
(1294, 'PE'),                              -- Vitinha (ATA)
(1295, 'ME'), (1295, 'ATA'),               -- Stephan El Shaarawy (PE)
(1296, 'MD'), (1296, 'PE'),                -- Lorenzo Venturino (PD)
-- Udinese
(1299, 'ZAG'), (1299, 'MD'),               -- Alessandro Zanoli (LD)
(1300, 'ME'), (1300, 'LD'),                -- Hassane Kamara (LE)
(1301, 'VOL'),                             -- Oumar Solet (ZAG)
(1302, 'LE'),                              -- David Alaba (ZAG)
(1304, 'MAT'), (1304, 'ME'),               -- Jurgen Ekkelenkamp (MC)
(1305, 'MC'),                              -- Jesper Karlström (VOL)
(1306, 'VOL'), (1306, 'MAT'),              -- Sandi Lovrić (MC)
(1307, 'VOL'), (1307, 'MAT'),              -- Jakub Piotrowski (MC)
(1308, 'MAT'), (1308, 'VOL'),              -- Lennon Miller (MC)
(1309, 'PD'), (1309, 'MAT'),               -- Nicolò Zaniolo (ATA)
(1312, 'PE'), (1312, 'MAT'),               -- Lazar Jovanovic (PD)
-- Parma
(1315, 'ZAG'), (1315, 'MD'),               -- Enrico Delprato (LD)
(1316, 'ME'),                              -- Emanuele Valeri (LE)
(1320, 'MC'),                              -- Mandela Keita (VOL)
(1321, 'VOL'), (1321, 'MAT'),              -- Adrián Bernabé (MC)
(1322, 'VOL'), (1322, 'MAT'),              -- Vincent Sierro (MC)
(1323, 'MC'),                              -- Hans Nicolussi Caviglia (VOL)
(1324, 'VOL'), (1324, 'MAT'),              -- Christian Ordóñez (MC)
(1325, 'ATA'), (1325, 'PD'),               -- El Bilal Touré (PE)
(1326, 'PD'),                              -- Matija Frigan (ATA)
(1328, 'PE'), (1328, 'ATA'),               -- Pontus Almqvist (PD)
-- Cagliari
(1331, 'MD'), (1331, 'ZAG'),               -- Yukinari Sugawara (LD)
(1332, 'ZAG'), (1332, 'ME'),               -- Adam Obert (LE)
(1334, 'LD'),                              -- Zé Pedro (ZAG)
(1335, 'LE'),                              -- Juan Rodríguez (ZAG)
(1336, 'VOL'), (1336, 'MAT'),              -- Michel Adopo (MC)
(1337, 'MC'),                              -- Harry Winks (VOL)
(1338, 'MAT'),                             -- Jacopo Fazzini (MC)
(1339, 'PE'), (1339, 'ATA'),               -- Daniel Maldini (MAT)
(1340, 'VOL'),                             -- Alessandro Deiola (MC)
(1341, 'PD'),                              -- M'Bala Nzola (ATA)
(1342, 'ME'), (1342, 'PD'),                -- Mattia Felici (PE)
-- Venezia
(1347, 'LE'),                              -- Thierry Correia (LD)
(1349, 'LE'),                              -- Marin Šverko (ZAG)
(1351, 'LD'),                              -- Joël Schingtienne (ZAG)
(1352, 'MC'),                              -- Gianluca Busio (VOL)
(1353, 'VOL'), (1353, 'MAT'),              -- Simon Sohm (MC)
(1354, 'VOL'),                             -- Toma Bašić (MC)
(1355, 'MAT'),                             -- Kike Pérez (MC)
(1356, 'VOL'),                             -- Matteo Dagasso (MC)
(1359, 'PD'), (1359, 'PE'),                -- John Yeboah (ATA)
-- Frosinone
(1363, 'ZAG'), (1363, 'LE'),               -- Anthony Oyono (LD)
(1364, 'ME'), (1364, 'LD'),                -- Aleksa Terzić (LE)
(1365, 'LD'), (1365, 'LE'),                -- Kevin Akpoguma (ZAG)
(1366, 'LD'),                              -- Gabriele Calvani (ZAG)
(1367, 'LD'),                              -- Ilario Monterisi (ZAG)
(1368, 'MC'), (1368, 'ME'),                -- Romano Schmid (MAT)
(1369, 'ZAG'), (1369, 'MC'),               -- Florian Grillitsch (VOL)
(1370, 'MC'),                              -- Giacomo Calò (VOL)
(1371, 'VOL'), (1371, 'MD'),               -- Patrizio Masini (MC)
(1372, 'MAT'),                             -- Luis Hasa (MC)
(1373, 'MAT'), (1373, 'PE'),               -- Farès Ghedjemis (PD)
(1375, 'PD'), (1375, 'ATA'),               -- Giorgi Kvernadze (PE)
-- Monza
(1379, 'MD'), (1379, 'LE'),                -- Samuele Birindelli (LD)
(1380, 'ME'), (1380, 'PE'),                -- Ricardo Mangas (LE)
(1382, 'LE'),                              -- Andrea Carboni (ZAG)
(1384, 'MAT'), (1384, 'VOL'),              -- Matteo Pessina (MC)
(1385, 'ME'), (1385, 'MAT'),               -- Michael Folorunsho (MC)
(1386, 'PD'), (1386, 'MC'),                -- Andrea Colpani (MAT)
(1387, 'MAT'), (1387, 'MD'),               -- Ebenezer Akinsanmiro (MC)
(1388, 'ATA'),                             -- Cyril Ngonge (PD)
(1389, 'PE'), (1389, 'ATA'),               -- Exequiel Zeballos (PD)
(1391, 'PE'),                              -- Dany Mota (ATA)
(1392, 'MC'),                              -- Idrissa Touré (MD)
-- Lecce
(1396, 'ME'),                              -- Antonino Gallo (LE)
(1400, 'VOL'), (1400, 'MAT'),              -- Ivan Ilić (MC)
(1401, 'VOL'), (1401, 'MAT'),              -- Lassana Coulibaly (MC)
(1402, 'MAT'),                             -- Medon Berisha (MC)
(1403, 'MAT'),                             -- Youssef Maleh (MC)
(1404, 'ATA'), (1404, 'MAT'),              -- Santiago Pierotti (PD)
(1405, 'PD'), (1405, 'PE'),                -- Willem Geubbels (ATA)
(1407, 'ME'), (1407, 'ATA'),               -- Joël Monteiro (PE)
(1408, 'PE'), (1408, 'ATA'),               -- Konan N’Dri (PD)
-- Monaco
(1411, 'MD'), (1411, 'PD'),                -- Vanderson (LD)
(1412, 'ME'),                              -- Nazinho (LE)
(1414, 'LD'), (1414, 'LE'),                -- Christian Mawissa (ZAG)
(1415, 'VOL'), (1415, 'LD'),               -- Eric Dier (ZAG)
(1416, 'VOL'), (1416, 'MAT'),              -- Lamine Camara (MC)
(1417, 'MC'), (1417, 'ZAG'),               -- Denis Zakaria (VOL)
(1418, 'MC'), (1418, 'PE'),                -- Aleksandr Golovin (MAT)
(1419, 'VOL'),                             -- Mamadou Coulibaly (MC)
(1420, 'PD'), (1420, 'MAT'),               -- Takumi Minamino (PE)
(1422, 'MAT'), (1422, 'PD'),               -- Ansu Fati (PE)
(1423, 'PE'), (1423, 'PD'),                -- Matthis Abline (ATA)
-- Strasbourg
(1427, 'LD'), (1427, 'LE'),                -- Lucas Høgsberg (ZAG)
(1428, 'PE'), (1428, 'ME'),                -- Oso (LE)
(1429, 'VOL'), (1429, 'LD'),               -- Ismaël Doukouré (ZAG)
(1430, 'VOL'),                             -- Karim Coulibaly (ZAG)
(1431, 'LD'),                              -- Jeyland Mitchell (ZAG)
(1432, 'MC'),                              -- Dário Essugo (VOL)
(1433, 'MAT'),                             -- Samir El Mourabet (MC)
(1434, 'PD'), (1434, 'PE'),                -- Giovanni Reyna (MAT)
(1435, 'VOL'),                             -- Pape Demba Diop (MC)
(1437, 'MAT'), (1437, 'ME'),               -- Sebastian Nanasi (PE)
(1438, 'PD'), (1438, 'MAT'),               -- Martial Godo (PE)
(1440, 'PE'),                              -- Gessime Yassine (PD)
-- Lyon
(1443, 'MD'), (1443, 'LE'),                -- Zachary Athekame (LD)
(1444, 'ZAG'), (1444, 'ME'),               -- Nicolás Tagliafico (LE)
(1445, 'LE'),                              -- Moussa Niakhaté (ZAG)
(1446, 'LD'), (1446, 'LE'),                -- Ruben Kluivert (ZAG)
(1447, 'LD'),                              -- Clinton Mata (ZAG)
(1448, 'VOL'), (1448, 'MAT'),              -- Corentin Tolisso (MC)
(1449, 'MC'),                              -- Tyler Morton (VOL)
(1450, 'MC'), (1450, 'ATA'),               -- Pavel Sulc (MAT)
(1451, 'MC'),                              -- Tanner Tessmann (VOL)
(1452, 'VOL'),                             -- Mads Bidstrup (MC)
(1453, 'PE'),                              -- Loïs Openda (ATA)
(1454, 'PE'), (1454, 'ATA'),               -- Ernest Nuamah (PD)
(1455, 'ATA'), (1455, 'ME'),               -- Keito Nakamura (PE)
(1456, 'MC'), (1456, 'PD'),                -- Noah Nartey (MAT)
-- Rennes
(1459, 'MD'), (1459, 'PD'),                -- Przemyslaw Frankowski (LD)
(1460, 'ME'),                              -- Quentin Merlin (LE)
(1462, 'LD'),                              -- Anthony Rouault (ZAG)
(1464, 'VOL'),                             -- Valentin Rongier (MC)
(1465, 'VOL'), (1465, 'MAT'),              -- Mahdi Camara (MC)
(1466, 'MC'), (1466, 'PD'),                -- Sebastian Szymański (MAT)
(1467, 'MAT'),                             -- Djaoui Cissé (MC)
(1469, 'MAT'), (1469, 'PD'),               -- Ludovic Blas (MD)
(1470, 'PE'), (1470, 'MD'),                -- Mousa Al-Tamari (PD)
(1471, 'PD'), (1471, 'PE'),                -- Eliezer Mayenda (ATA)
(1472, 'PD'),                              -- Boulaye Dia (ATA)
-- Lille
(1475, 'PD'), (1475, 'MD'),                -- Tiago Santos (LD)
(1478, 'LD'),                              -- Nathan Ngoy (ZAG)
(1479, 'ZAG'), (1479, 'ME'),               -- Calvin Verdonk (LE)
(1480, 'PE'), (1480, 'PD'),                -- Hákon Arnar Haraldsson (MAT)
(1481, 'MC'),                              -- Benjamin André (VOL)
(1482, 'MC'),                              -- Nabil Bentaleb (VOL)
(1483, 'MC'),                              -- Ngal'ayel Mukau (VOL)
(1484, 'MAT'),                             -- Maurits Kjærgaard (MC)
(1485, 'MD'), (1485, 'PE'),                -- Dilane Bakwa (PD)
(1487, 'PD'), (1487, 'PE'),                -- Hamza Igamane (ATA)
(1488, 'MAT'), (1488, 'PD'),               -- Osame Sahraoui (PE)
-- Lens
(1491, 'MD'),                              -- Saud Abdulhamid (LD)
(1492, 'ME'), (1492, 'ZAG'),               -- Matthieu Udol (LE)
(1494, 'LD'),                              -- Ismaëlo Ganiou (ZAG)
(1496, 'VOL'), (1496, 'MD'),               -- Amadou Haidara (MC)
(1497, 'MAT'),                             -- Michaël Cuisance (MC)
(1498, 'VOL'),                             -- Yacine Titraoui (MC)
(1499, 'VOL'),                             -- Andrija Bulatovic (MC)
(1501, 'MAT'), (1501, 'ATA'),              -- Florian Thauvin (PD)
(1502, 'PE'),                              -- Franjo Ivanović (ATA)
(1503, 'ATA'), (1503, 'PD'),               -- Abdallah Sima (PE)
(1504, 'ME'), (1504, 'PD'),                -- Michal Skoras (PE)
-- Paris FC
(1507, 'MD'), (1507, 'LE'),                -- Hamari Traoré (LD)
(1509, 'LE'),                              -- Otávio (ZAG)
(1512, 'MC'),                              -- Maxime Lopez (VOL)
(1513, 'MC'),                              -- Pierre Lees-Melou (VOL)
(1514, 'ATA'), (1514, 'PE'),               -- Pablo Pagis (MAT)
(1515, 'VOL'),                             -- Patrick Zabi (MC)
(1516, 'MAT'), (1516, 'ATA'),              -- Ilan Kebbal (PD)
(1517, 'ATA'), (1517, 'PD'),               -- Moses Simon (PE)
(1518, 'MAT'), (1518, 'PE'),               -- Jonathan Ikoné (PD)
(1519, 'PE'), (1519, 'PD'),                -- Lassine Sinayoko (ATA)
-- Olympique de Marseille
(1523, 'MD'), (1523, 'PD'),                -- Timothy Weah (LD)
(1524, 'ME'), (1524, 'ZAG'),               -- Emerson (LE)
(1526, 'LD'), (1526, 'VOL'),               -- CJ Egan-Riley (ZAG)
(1527, 'LE'),                              -- Derek Cornelius (ZAG)
(1528, 'MC'),                              -- Pierre-Emile Højbjerg (VOL)
(1529, 'MC'), (1529, 'ME'),                -- Angel Gomes (MAT)
(1530, 'ZAG'), (1530, 'MC'),               -- Geoffrey Kondogbia (VOL)
(1531, 'MAT'), (1531, 'VOL'),              -- Himad Abdelli (MC)
(1532, 'MC'),                              -- Tochukwu Nnadi (VOL)
(1533, 'PE'),                              -- Amine Gouiri (ATA)
(1534, 'PD'), (1534, 'MAT'),               -- Igor Paixão (PE)
(1535, 'PE'), (1535, 'MAT'),               -- Amine Harit (PD)
-- Nice
(1539, 'MD'),                              -- Jonathan Clauss (LD)
(1540, 'LD'), (1540, 'ME'),                -- Ali Abdi (LE)
(1542, 'VOL'),                             -- Youssouf Ndayishimiye (ZAG)
(1543, 'LD'),                              -- Antoine Mendy (ZAG)
(1544, 'MD'), (1544, 'VOL'),               -- Hicham Boudaoui (MC)
(1545, 'VOL'), (1545, 'MAT'),              -- Morgan Sanson (MC)
(1546, 'MC'),                              -- Salis Abdul Samed (VOL)
(1547, 'MC'),                              -- Laurent Abergel (VOL)
(1548, 'ATA'), (1548, 'PD'),               -- Mohamed Amoura (PE)
(1549, 'MAT'), (1549, 'PD'),               -- Sofiane Diop (PE)
(1551, 'MAT'), (1551, 'PE'),               -- Gauthier Hein (PD)
(1552, 'PE'), (1552, 'ATA'),               -- Nathan Ngoumou (PD)
-- Toulouse
(1555, 'MD'), (1555, 'PD'),                -- Rafik Messali (LD)
(1556, 'ME'), (1556, 'ZAG'),               -- Christ Tapé (LE)
(1560, 'MAT'), (1560, 'VOL'),              -- Cristian Cásseres Jr. (MC)
(1561, 'MAT'),                             -- Niklas Schmidt (MC)
(1562, 'ZAG'),                             -- Niko Sigur (VOL)
(1563, 'VOL'),                             -- Mathis Amougou (MC)
(1564, 'VOL'), (1564, 'MAT'),              -- Abu Francis (MC)
(1565, 'ME'), (1565, 'PD'),                -- Aron Dønnum (MD)
(1566, 'PD'),                              -- Santiago Hidalgo (ATA)
(1567, 'PD'),                              -- Casper Tengstedt (ATA)
-- Lorient
(1571, 'LE'),                              -- Alec Georgen (LD)
(1572, 'ME'),                              -- Arsène Kouassi (LE)
(1574, 'LD'),                              -- Formose Mendy (ZAG)
(1576, 'MAT'), (1576, 'VOL'),              -- Arthur Avom (MC)
(1577, 'VOL'), (1577, 'MAT'),              -- Noah Cadiou (MC)
(1578, 'MC'),                              -- Jean-Victor Makengo (MAT)
(1579, 'MAT'), (1579, 'VOL'),              -- Noah Mbamba (MC)
(1580, 'LD'), (1580, 'ME'),                -- Théo Le Bris (MD)
(1581, 'PD'), (1581, 'PE'),                -- Aiyegun Tosin (ATA)
(1582, 'LD'), (1582, 'PD'),                -- Panos Katseris (MD)
-- Auxerre
(1587, 'MD'), (1587, 'LE'),                -- Marvin Senaya (LD)
(1588, 'ME'),                              -- Fredrik Oppegård (LE)
(1589, 'LE'),                              -- Clément Akpa (ZAG)
(1590, 'LD'),                              -- Axel Tuanzebe (ZAG)
(1591, 'LD'),                              -- Sinaly Diomandé (ZAG)
(1592, 'MAT'),                             -- Kévin Danois (MC)
(1593, 'MD'), (1593, 'MC'),                -- Romain Faivre (MAT)
(1594, 'ZAG'),                             -- Arthur Piedfort (VOL)
(1595, 'MC'), (1595, 'ZAG'),               -- Pierre Ekwah (VOL)
(1596, 'MC'),                              -- Assane Dioussé (VOL)
(1597, 'PD'),                              -- Cameron Archer (ATA)
(1598, 'ATA'), (1598, 'MAT'),              -- Danny Namaso (PE)
(1599, 'PD'), (1599, 'PE'),                -- Rémy Labeau Lascary (ATA)
(1600, 'PD'),                              -- Aristide Zossou (PE)
-- Brest
(1603, 'LE'),                              -- Kenny Lala (LD)
(1604, 'ME'),                              -- Bradley Locko (LE)
(1606, 'VOL'),                             -- Raphaël Le Guen (ZAG)
(1608, 'VOL'),                             -- Hugo Magnetti (MC)
(1609, 'ATA'), (1609, 'PE'),               -- Kamory Doumbia (MAT)
(1610, 'MC'),                              -- Joris Chotard (VOL)
(1611, 'VOL'), (1611, 'MAT'),              -- Lucas Tousart (MC)
(1612, 'MC'),                              -- Mamady Diambou (VOL)
(1614, 'PD'), (1614, 'PE'),                -- Mama Baldé (ATA)
(1615, 'ATA'), (1615, 'PE'),               -- Giovani Versini (PD)
(1616, 'PD'), (1616, 'ATA'),               -- Pathé Mboup (PE)
-- Angers
(1619, 'MD'),                              -- Carlens Arcus (LD)
(1620, 'ME'),                              -- Joseph Kalulu (LE)
(1621, 'LE'),                              -- Jordan Lefort (ZAG)
(1622, 'VOL'),                             -- Ousmane Camara (ZAG)
(1624, 'VOL'),                             -- Haris Belkebla (MC)
(1625, 'VOL'),                             -- Branco van den Boomen (MC)
(1626, 'MD'), (1626, 'VOL'),               -- Yassin Belkhdim (MC)
(1627, 'MC'),                              -- Louis Mouton (MAT)
(1628, 'PD'),                              -- Amine Sbaï (PE)
(1630, 'PE'),                              -- Jim Allevinah (PD)
(1631, 'PD'),                              -- Amine El Ouazzani (ATA)
(1632, 'ME'), (1632, 'MAT'),               -- Anthony Bermont (PE)
-- Le Havre
(1635, 'LE'),                              -- Elias Jelert (LD)
(1636, 'PE'),                              -- Enzo Koffi (LE)
(1637, 'VOL'),                             -- Ayumu Seko (ZAG)
(1638, 'LE'),                              -- Ahmed Touba (ZAG)
(1640, 'VOL'), (1640, 'MAT'),              -- Rassoul Ndiaye (MC)
(1641, 'ZAG'), (1641, 'MC'),               -- Junior Mwanga (VOL)
(1645, 'PD'),                              -- Rayan Fofana (ATA)
(1646, 'PD'),                              -- Mbwana Samatta (ATA)
(1647, 'ATA'), (1647, 'PD'),               -- Felix Mambimbi (PE)
(1648, 'PE'), (1648, 'PD'),                -- Kaito Mizuta (MAT)
-- Troyes
(1651, 'ZAG'),                             -- Yvann Titi (LD)
(1652, 'ME'),                              -- Ismaël Boura (LE)
(1653, 'VOL'),                             -- Junior Diaz (ZAG)
(1654, 'LE'),                              -- Paolo Gozzi (ZAG)
(1655, 'VOL'), (1655, 'LD'),               -- Adrien Monfray (ZAG)
(1656, 'VOL'),                             -- Antoine Mille (MC)
(1657, 'MAT'),                             -- Mouhamed Diop (MC)
(1658, 'MC'),                              -- Dermane Karim (MAT)
(1659, 'VOL'), (1659, 'MAT'),              -- Iron Gomis (MC)
(1660, 'PE'),                              -- Jérémy Le Douaron (ATA)
(1661, 'MAT'),                             -- Hugo Picard (ME)
(1662, 'MAT'), (1662, 'MD'),               -- Merwan Ifnaoui (PD)
(1663, 'PE'), (1663, 'PD'),                -- Timothé Nkada (ATA)
(1664, 'PD'), (1664, 'PE'),                -- Renaud Ripart (ATA)
-- Le Mans
(1667, 'ZAG'), (1667, 'LE'),               -- Djibril Sidibé (LD)
(1668, 'ME'), (1668, 'PE'),                -- Lucas Calodat (LE)
(1670, 'LD'),                              -- Noa Boissé (ZAG)
(1671, 'LE'),                              -- Harold Voyer (ZAG)
(1672, 'MD'),                              -- Adil Bourabaa (MC)
(1673, 'MC'),                              -- Lucas Bretelle (VOL)
(1674, 'ZAG'),                             -- Alexandre Lauray (VOL)
(1675, 'VOL'),                             -- Edwin Quarshie (MC)
(1677, 'PE'), (1677, 'ATA'),               -- Billal Brahimi (PD)
(1678, 'PE'), (1678, 'PD'),                -- Louis Mafouta (ATA)
(1679, 'PD'), (1679, 'PE'),                -- Dame Gueye (ATA)
(1680, 'PD'), (1680, 'ATA'),               -- Erwan Colas (PE)
-- Borussia Dortmund
(1683, 'MD'), (1683, 'LE'),                -- Julian Ryerson (LD)
(1684, 'ME'),                              -- Daniel Svensson (LE)
(1685, 'LE'),                              -- Nico Schlotterbeck (ZAG)
(1686, 'VOL'), (1686, 'LD'),               -- Waldemar Anton (ZAG)
(1687, 'LE'),                              -- Ramy Bensebaini (ZAG)
(1688, 'MAT'), (1688, 'VOL'),              -- Felix Nmecha (MC)
(1689, 'MAT'), (1689, 'VOL'),              -- Jobe Bellingham (MC)
(1690, 'MAT'), (1690, 'ME'),               -- Marcel Sabitzer (MC)
(1691, 'MAT'), (1691, 'VOL'),              -- Joey Veerman (MC)
(1692, 'PD'), (1692, 'ATA'),               -- Ethan Nwaneri (MAT)
(1694, 'PD'), (1694, 'PE'),                -- Maximilian Beier (ATA)
(1695, 'PE'),                              -- Fábio Silva (ATA)
(1696, 'PE'),                              -- Giannis Konstantelias (MAT)
-- Bayer Leverkusen
(1699, 'ZAG'),                             -- Guéla Doué (LD)
(1700, 'ME'),                              -- Miguel Gutiérrez (LE)
(1701, 'LD'),                              -- Jarell Quansah (ZAG)
(1704, 'PE'), (1704, 'MC'),                -- Malik Tillman (MAT)
(1705, 'VOL'), (1705, 'MAT'),              -- Aleix García (MC)
(1706, 'MC'),                              -- Equi Fernández (VOL)
(1707, 'MC'), (1707, 'ZAG'),               -- Robert Andrich (VOL)
(1708, 'MC'), (1708, 'ATA'),               -- Ibrahim Maza (MAT)
(1709, 'PD'),                              -- Patrik Schick (ATA)
(1711, 'PE'), (1711, 'MAT'),               -- Moussa Diaby (PD)
(1712, 'ATA'), (1712, 'MAT'),              -- Martin Terrier (PE)
-- RB Leipzig
(1715, 'MD'), (1715, 'PD'),                -- Ridle Baku (LD)
(1716, 'ME'),                              -- David Raum (LE)
(1718, 'VOL'),                             -- Willi Orbán (ZAG)
(1720, 'MC'), (1720, 'PE'),                -- Christoph Baumgartner (MAT)
(1721, 'MC'), (1721, 'ZAG'),               -- Nicolas Seiwald (VOL)
(1722, 'VOL'),                             -- Neil El Aynaoui (MC)
(1723, 'MAT'), (1723, 'VOL'),              -- Rocco Reitz (MC)
(1724, 'MAT'),                             -- Assan Ouédraogo (MC)
(1725, 'MAT'), (1725, 'PE'),               -- Christopher Nkunku (ATA)
(1726, 'PD'), (1726, 'ME'),                -- Antonio Nusa (PE)
-- Stuttgart
(1731, 'MD'), (1731, 'LE'),                -- Josha Vagnoman (LD)
(1732, 'ME'),                              -- Maximilian Mittelstädt (LE)
(1734, 'LE'),                              -- Ramon Hendriks (ZAG)
(1735, 'VOL'),                             -- Finn Jeltsch (ZAG)
(1736, 'MC'),                              -- Angelo Stiller (VOL)
(1737, 'ZAG'),                             -- Atakan Karazor (VOL)
(1738, 'MC'), (1738, 'PE'),                -- Bilal El Khannouss (MAT)
(1739, 'MAT'),                             -- Nikolas Nartey (MC)
(1740, 'PD'), (1740, 'ATA'),               -- Chris Führich (PE)
(1742, 'PD'), (1742, 'PE'),                -- Ermedin Demirovic (ATA)
(1743, 'PE'), (1743, 'ATA'),               -- Jamie Leweling (PD)
(1744, 'PE'), (1744, 'ATA'),               -- Tiago Tomás (PD)
-- Eintracht Frankfurt
(1747, 'LE'), (1747, 'MD'),                -- Elias Baum (LD)
(1748, 'ME'),                              -- Keita Kosugi (LE)
(1749, 'VOL'),                             -- Robin Koch (ZAG)
(1750, 'LD'),                              -- Nnamdi Collins (ZAG)
(1751, 'LE'),                              -- Lilian Brassier (ZAG)
(1752, 'ATA'), (1752, 'PE'),               -- Can Uzun (MAT)
(1753, 'ZAG'), (1753, 'MC'),               -- Raphael Onyedika (VOL)
(1754, 'PD'), (1754, 'PE'),                -- Mario Götze (MAT)
(1755, 'MC'), (1755, 'PE'),                -- Farès Chaïbi (MAT)
(1756, 'VOL'),                             -- Oscar Højlund (MC)
(1758, 'MD'), (1758, 'MAT'),               -- Ritsu Doan (PD)
(1759, 'PE'), (1759, 'MD'),                -- Ansgar Knauff (PD)
(1760, 'PE'), (1760, 'MAT'),               -- Younes Ebnoutalib (ATA)
-- Hoffenheim
(1763, 'MD'),                              -- Vladimír Coufal (LD)
(1764, 'ZAG'),                             -- Bernardo (LE)
(1766, 'LE'),                              -- Albian Hajdari (ZAG)
(1768, 'MC'),                              -- Leon Avdullahu (VOL)
(1769, 'MC'),                              -- Wouter Burger (VOL)
(1770, 'PD'), (1770, 'ATA'),               -- Bambasé Conté (MAT)
(1771, 'MC'),                              -- Cajetan Lenz (VOL)
(1772, 'PE'),                              -- Fisnik Asllani (ATA)
(1773, 'MAT'),                             -- Andrej Kramaric (ATA)
(1774, 'PD'), (1774, 'PE'),                -- Tim Lemperle (ATA)
(1775, 'PE'),                              -- Adam Hlozek (ATA)
(1776, 'PE'), (1776, 'MAT'),               -- Patrick Wimmer (PD)
-- Freiburg
(1779, 'MD'), (1779, 'LE'),                -- Philipp Treu (LD)
(1780, 'ME'),                              -- Christian Günter (LE)
(1781, 'VOL'),                             -- Philipp Lienhart (ZAG)
(1782, 'VOL'), (1782, 'LD'),               -- Matthias Ginter (ZAG)
(1783, 'LD'),                              -- Max Rosenfelder (ZAG)
(1784, 'VOL'),                             -- Maximilian Eggestein (MC)
(1786, 'MC'),                              -- Patrick Osterhage (VOL)
(1787, 'MC'),                              -- Rihito Yamamoto (VOL)
(1788, 'MAT'), (1788, 'ME'),               -- Vincenzo Grifo (PE)
(1790, 'MAT'), (1790, 'PD'),               -- Yuito Suzuki (ATA)
(1791, 'PE'),                              -- Niklas Beste (PD)
(1792, 'PD'),                              -- Lucas Höler (ATA)
-- Köln
(1795, 'MD'),                              -- Sebastian Sebulonsen (LD)
(1796, 'ME'),                              -- Gideon Mensah (LE)
(1797, 'LE'),                              -- Luka Lochoshvili (ZAG)
(1798, 'VOL'),                             -- Joël Schmied (ZAG)
(1799, 'LD'),                              -- Rav van den Berg (ZAG)
(1800, 'MC'),                              -- Ellyes Skhiri (VOL)
(1801, 'MC'),                              -- Tom Krauß (VOL)
(1802, 'MAT'), (1802, 'VOL'),              -- Ísak Jóhannesson (MC)
(1803, 'MC'),                              -- Paul Okon-Engstler (VOL)
(1804, 'MAT'), (1804, 'PD'),               -- Said El Mala (PE)
(1805, 'PD'),                              -- Luca Waldschmidt (ATA)
(1806, 'PE'),                              -- Ragnar Ache (ATA)
(1807, 'PE'), (1807, 'MAT'),               -- Linton Maina (PD)
(1808, 'PE'), (1808, 'MAT'),               -- Mikey Moore (PD)
-- Augsburg
(1811, 'MD'),                              -- Marius Wolf (LD)
(1812, 'ME'), (1812, 'ZAG'),               -- Hennes Behrens (LE)
(1814, 'VOL'),                             -- Jeffrey Gouweleeuw (ZAG)
(1816, 'PD'), (1816, 'MC'),                -- Fabian Rieder (MAT)
(1817, 'VOL'),                             -- Han-Noah Massengo (MC)
(1818, 'MC'), (1818, 'ME'),                -- Alexis Claude-Maurice (MAT)
(1819, 'ZAG'),                             -- Robin Fellhauer (VOL)
(1820, 'PE'), (1820, 'MD'),                -- Anton Kade (MAT)
(1823, 'MC'), (1823, 'ATA'),               -- Mert Kömür (MAT)
(1824, 'MAT'), (1824, 'PD'),               -- Arijon Ibrahimovic (PE)
-- Mainz 05
(1827, 'MD'),                              -- Anthony Caci (LD)
(1828, 'LD'), (1828, 'ME'),                -- Phillipp Mwene (LE)
(1829, 'LD'),                              -- Stefan Posch (ZAG)
(1830, 'VOL'),                             -- Dominik Kohr (ZAG)
(1833, 'MC'),                              -- Nadiem Amiri (MAT)
(1834, 'PD'), (1834, 'PE'),                -- Paul Nebel (MAT)
(1835, 'ATA'), (1835, 'MC'),               -- Jae-sung Lee (MAT)
(1836, 'ZAG'),                             -- Lennard Maloney (VOL)
(1837, 'PD'), (1837, 'PE'),                -- Benedict Hollerbach (ATA)
(1839, 'MD'), (1839, 'ATA'),               -- Silas (PD)
(1840, 'ATA'), (1840, 'PD'),               -- Sheraldo Becker (PE)
-- Hamburger SV
(1843, 'MD'), (1843, 'LE'),                -- Zakaria El Ouahdi (LD)
(1844, 'ME'), (1844, 'ZAG'),               -- Miro Muheim (LE)
(1845, 'LE'),                              -- Jordan Torunarigha (ZAG)
(1846, 'LD'),                              -- Nicolás Capaldo (ZAG)
(1848, 'MC'), (1848, 'PD'),                -- Fábio Vieira (MAT)
(1849, 'VOL'),                             -- Albert Sambi Lokonga (MC)
(1850, 'MC'),                              -- Nicolai Remberg (VOL)
(1851, 'PE'), (1851, 'MC'),                -- Albert Grønbaek (MAT)
(1852, 'MAT'), (1852, 'VOL'),              -- Bilal Nadir (MC)
(1853, 'PD'),                              -- Terem Moffi (ATA)
(1855, 'PD'),                              -- Alexander Røssing-Lelesiit (PE)
(1856, 'MC'), (1856, 'PE'),                -- Immanuel Pherai (MAT)
-- Borussia Mönchengladbach
(1859, 'MD'), (1859, 'LE'),                -- Joe Scally (LD)
(1860, 'ME'), (1860, 'PE'),                -- Lukas Ullrich (LE)
(1861, 'VOL'),                             -- Ko Itakura (ZAG)
(1862, 'LD'), (1862, 'LE'),                -- Kevin Diks (ZAG)
(1863, 'LE'),                              -- Fabio Chiarodia (ZAG)
(1864, 'ZAG'), (1864, 'MC'),               -- Philipp Sander (VOL)
(1865, 'MD'), (1865, 'MAT'),               -- Jens Castrop (MC)
(1866, 'MAT'), (1866, 'VOL'),              -- Florian Neuhaus (MC)
(1867, 'PD'), (1867, 'MAT'),               -- Hugo Bolin (PE)
(1868, 'VOL'),                             -- Enzo Leopold (MC)
(1870, 'PE'),                              -- Nicolas Kühn (PD)
(1871, 'MD'), (1871, 'PE'),                -- Franck Honorat (PD)
(1872, 'MAT'), (1872, 'PD'),               -- Robin Hack (PE)
-- Werder Bremen
(1875, 'MD'), (1875, 'PD'),                -- Mitchell Weiser (LD)
(1876, 'ME'), (1876, 'PE'),                -- Olivier Deman (LE)
(1877, 'LE'),                              -- Marco Friedl (ZAG)
(1880, 'VOL'), (1880, 'MAT'),              -- Jens Stage (MC)
(1881, 'MC'),                              -- Senne Lynen (VOL)
(1882, 'VOL'),                             -- Ludovit Reis (MC)
(1883, 'PD'), (1883, 'PE'),                -- Chuki (MAT)
(1884, 'MC'),                              -- Youri Regeer (VOL)
(1886, 'ATA'), (1886, 'PD'),               -- Marco Grüll (PE)
(1887, 'ATA'), (1887, 'PE'),               -- Justin Njinmah (PD)
(1888, 'ATA'),                             -- Eren Dinkçi (PD)
-- Union Berlin
(1891, 'MD'), (1891, 'LE'),                -- Josip Juranovic (LD)
(1892, 'ME'),                              -- Derrick Köhn (LE)
(1895, 'LE'), (1895, 'VOL'),               -- Felix Uduokhai (ZAG)
(1896, 'MC'), (1896, 'ZAG'),               -- Rani Khedira (VOL)
(1897, 'VOL'), (1897, 'MAT'),              -- András Schäfer (MC)
(1898, 'MC'),                              -- Aljoscha Kemlein (VOL)
(1899, 'MD'), (1899, 'MAT'),               -- Janik Haberer (MC)
(1900, 'PD'), (1900, 'PE'),                -- Woo-yeong Jeong (MAT)
(1901, 'PD'),                              -- Andrej Ilic (ATA)
(1902, 'PE'), (1902, 'PD'),                -- Emmanuel Latte Lath (ATA)
(1903, 'PD'),                              -- Oliver Burke (ATA)
(1904, 'LE'),                              -- Robert Skov (ME)
-- Schalke 04
(1907, 'MD'),                              -- Adrian Gantenbein (LD)
(1908, 'ME'),                              -- Robin Gosens (LE)
(1909, 'LE'),                              -- Maximilian Wöber (ZAG)
(1911, 'VOL'), (1911, 'LD'),               -- Mertcan Ayhan (ZAG)
(1912, 'MAT'), (1912, 'VOL'),              -- Soufiane El-Faouzi (MC)
(1913, 'MC'), (1913, 'ZAG'),               -- Ron Schallenberg (VOL)
(1915, 'MC'), (1915, 'ME'),                -- Adil Aouchiche (MAT)
(1916, 'ATA'), (1916, 'PD'),               -- Kenan Karaman (MAT)
(1918, 'PD'), (1918, 'PE'),                -- Moussa Sylla (ATA)
(1919, 'PE'), (1919, 'PD'),                -- Hee-chan Hwang (ATA)
(1920, 'ME'), (1920, 'MC'),                -- Junior Dina Ebimbe (MD)
-- Elversberg
(1923, 'LE'),                              -- Jan Gyamerah (LD)
(1924, 'ME'), (1924, 'PE'),                -- Lasse Günther (LE)
(1925, 'LD'), (1925, 'VOL'),               -- Luca Sirch (ZAG)
(1926, 'LD'),                              -- Lukas Pinckert (ZAG)
(1927, 'VOL'),                             -- Maximilian Rohr (ZAG)
(1928, 'MC'),                              -- Lukasz Poreba (VOL)
(1930, 'MC'),                              -- Amara Condé (VOL)
(1931, 'PD'), (1931, 'MC'),                -- Noah Darvich (MAT)
(1932, 'MC'), (1932, 'PE'),                -- Francis Onyeka (MAT)
(1933, 'PD'),                              -- David Mokwa (ATA)
(1935, 'MAT'), (1935, 'ATA'),              -- Lukas Petkov (PD)
(1936, 'MAT'), (1936, 'PD'),               -- Tom Zimmerschied (PE)
-- Paderborn 07
(1939, 'LD'), (1939, 'PD'),                -- Ruben Müller (MD)
(1940, 'MD'),                              -- Raphael Obermair (ME)
(1941, 'VOL'),                             -- Felix Götze (ZAG)
(1942, 'VOL'),                             -- Tjark Scheller (ZAG)
(1944, 'MC'),                              -- Santiago Castañeda (VOL)
(1945, 'MAT'),                             -- Laurin Ulrich (MC)
(1946, 'MD'), (1946, 'MAT'),               -- Sebastian Klaas (MC)
(1947, 'MAT'),                             -- Luka Duric (MC)
(1948, 'MAT'), (1948, 'PE'),               -- Marvin Pieringer (ATA)
(1949, 'PE'), (1949, 'ATA'),               -- Rayan Philippe (PD)
(1950, 'LD'),                              -- Laurin Curda (MD)
(1951, 'MAT'), (1951, 'ATA'),              -- Gabriel Vidovic (PE)
-- Inglaterra
(1955, 'MD'),                              -- Reece James (LD)
(1957, 'VOL'),                             -- Marc Guéhi (ZAG)
(1958, 'LD'), (1958, 'VOL'),               -- John Stones (ZAG)
(1959, 'LD'),                              -- Jarell Quansah (ZAG)
(1960, 'VOL'),                             -- Declan Rice (MC)
(1961, 'MC'), (1961, 'ME'),                -- Jude Bellingham (MAT)
(1962, 'MC'),                              -- Elliot Anderson (VOL)
(1963, 'PD'), (1963, 'PE'),                -- Morgan Rogers (MAT)
(1964, 'MC'), (1964, 'PE'),                -- Eberechi Eze (MAT)
(1966, 'MD'), (1966, 'PE'),                -- Bukayo Saka (PD)
(1967, 'ATA'), (1967, 'PD'),               -- Anthony Gordon (PE)
(1968, 'ATA'), (1968, 'PD'),               -- Marcus Rashford (PE)
-- Alemanha
(1971, 'ME'),                              -- David Raum (LE)
(1972, 'ME'),                              -- Nathaniel Brown (LE)
(1973, 'LE'),                              -- Nico Schlotterbeck (ZAG)
(1976, 'MC'),                              -- Joshua Kimmich (VOL)
(1977, 'MC'),                              -- Aleksandar Pavlović (VOL)
(1978, 'PD'), (1978, 'PE'),                -- Florian Wirtz (MAT)
(1979, 'MC'), (1979, 'PE'),                -- Jamal Musiala (MAT)
(1980, 'MC'),                              -- Angelo Stiller (VOL)
(1981, 'MAT'), (1981, 'PD'),               -- Kai Havertz (ATA)
(1982, 'MAT'),                             -- Nick Woltemade (ATA)
(1983, 'MAT'), (1983, 'PE'),               -- Leroy Sané (PD)
-- Espanha
(1987, 'MD'),                              -- Pedro Porro (LD)
(1988, 'ME'),                              -- Marc Cucurella (LE)
(1990, 'LD'), (1990, 'VOL'),               -- Eric García (ZAG)
(1992, 'MC'),                              -- Rodri (VOL)
(1993, 'MAT'),                             -- Pedri (MC)
(1994, 'MC'),                              -- Martín Zubimendi (VOL)
(1995, 'MAT'), (1995, 'VOL'),              -- Fabián Ruiz (MC)
(1996, 'ATA'), (1996, 'PE'),               -- Dani Olmo (MAT)
(1997, 'PE'),                              -- Lamine Yamal (PD)
(1998, 'PD'),                              -- Nico Williams (PE)
(1999, 'PD'), (1999, 'PE'),                -- Ferran Torres (ATA)
(2000, 'PD'), (2000, 'PE'),                -- Mikel Oyarzabal (ATA)
-- Argentina
(2003, 'MD'),                              -- Nahuel Molina (LD)
(2004, 'ME'), (2004, 'ZAG'),               -- Nicolás Tagliafico (LE)
(2006, 'LE'), (2006, 'VOL'),               -- Lisandro Martínez (ZAG)
(2008, 'MAT'), (2008, 'VOL'),              -- Enzo Fernández (MC)
(2009, 'MAT'), (2009, 'VOL'),              -- Alexis Mac Allister (MC)
(2010, 'MAT'), (2010, 'MD'),               -- Rodrigo De Paul (MC)
(2011, 'ATA'), (2011, 'PD'),               -- Nico Paz (MAT)
(2012, 'MC'),                              -- Giovani Lo Celso (MAT)
(2013, 'ATA'),                             -- Lionel Messi (PD)
(2014, 'PD'), (2014, 'PE'),                -- Julián Alvarez (ATA)
-- Noruega
(2019, 'LE'), (2019, 'MD'),                -- Julian Ryerson (LD)
(2020, 'ME'),                              -- David Møller Wolfe (LE)
(2021, 'LD'), (2021, 'LE'),                -- Kristoffer Ajer (ZAG)
(2022, 'LD'), (2022, 'LE'),                -- Torbjørn Heggem (ZAG)
(2024, 'MC'), (2024, 'PD'),                -- Martin Ødegaard (MAT)
(2025, 'MC'),                              -- Sander Berge (VOL)
(2026, 'VOL'),                             -- Fredrik Aursnes (MC)
(2027, 'MAT'),                             -- Kristian Thorstvedt (MC)
(2028, 'MC'),                              -- Patrick Berg (VOL)
(2030, 'PD'), (2030, 'PE'),                -- Alexander Sørloth (ATA)
(2031, 'ME'), (2031, 'PD'),                -- Antonio Nusa (PE)
-- Bélgica
(2035, 'LE'), (2035, 'MD'),                -- Timothy Castagne (LD)
(2036, 'ME'), (2036, 'PE'),                -- Maxim De Cuyper (LE)
(2037, 'LE'),                              -- Arthur Theate (ZAG)
(2038, 'VOL'),                             -- Zeno Debast (ZAG)
(2039, 'LD'),                              -- Koni De Winter (ZAG)
(2040, 'MC'),                              -- Kevin De Bruyne (MAT)
(2041, 'ATA'), (2041, 'PD'),               -- Charles De Ketelaere (MAT)
(2042, 'MC'),                              -- Amadou Onana (VOL)
(2043, 'MAT'), (2043, 'VOL'),              -- Youri Tielemans (MC)
(2044, 'PD'),                              -- Alexis Saelemaekers (MD)
(2045, 'ME'), (2045, 'PD'),                -- Jérémy Doku (PE)
(2046, 'ATA'),                             -- Leandro Trossard (PE)
(2048, 'ATA'), (2048, 'PE'),               -- Dodi Lukébakio (PD)
-- Senegal
(2051, 'ME'), (2051, 'PE'),                -- El Hadji Malick Diouf (LE)
(2052, 'ME'), (2052, 'PE'),                -- Ismail Jakobs (LE)
(2054, 'LE'),                              -- Moussa Niakhaté (ZAG)
(2057, 'MAT'), (2057, 'VOL'),              -- Lamine Camara (MC)
(2058, 'VOL'),                             -- Pape Matar Sarr (MC)
(2059, 'MAT'), (2059, 'VOL'),              -- Habib Diarra (MC)
(2060, 'MC'),                              -- Idrissa Gueye (VOL)
(2061, 'MAT'), (2061, 'PD'),               -- Iliman Ndiaye (PE)
(2062, 'ATA'), (2062, 'PE'),               -- Ismaïla Sarr (PD)
(2063, 'PD'), (2063, 'PE'),                -- Nicolas Jackson (ATA)
(2064, 'ATA'), (2064, 'PD'),               -- Sadio Mané (PE)
-- Marrocos
(2067, 'LE'), (2067, 'MD'),                -- Achraf Hakimi (LD)
(2068, 'LE'), (2068, 'ZAG'),               -- Noussair Mazraoui (LD)
(2069, 'ME'),                              -- Anass Salah-Eddine (LE)
(2072, 'ATA'), (2072, 'MC'),               -- Ismael Saibari (MAT)
(2073, 'MC'), (2073, 'ZAG'),               -- Sofyan Amrabat (VOL)
(2074, 'VOL'),                             -- Neil El Aynaoui (MC)
(2075, 'MC'), (2075, 'PE'),                -- Bilal El Khannouss (MAT)
(2076, 'MAT'),                             -- Azzedine Ounahi (MC)
(2077, 'MAT'), (2077, 'PE'),               -- Brahim Díaz (PD)
(2078, 'PD'), (2078, 'PE'),                -- Ayoub El Kaabi (ATA)
(2079, 'MAT'), (2079, 'PE'),               -- Chemsdine Talbi (PD)
(2080, 'PD'), (2080, 'PE'),                -- Soufiane Rahimi (ATA)
-- Croácia
(2083, 'LE'), (2083, 'ZAG'),               -- Josip Stanisic (LD)
(2084, 'ZAG'),                             -- Joško Gvardiol (LE)
(2088, 'MAT'), (2088, 'VOL'),              -- Luka Modrić (MC)
(2089, 'MAT'), (2089, 'VOL'),              -- Mateo Kovacic (MC)
(2090, 'MC'), (2090, 'PE'),                -- Martin Baturina (MAT)
(2091, 'MAT'), (2091, 'VOL'),              -- Mario Pašalić (MC)
(2092, 'VOL'),                             -- Petar Sučić (MC)
(2093, 'MAT'),                             -- Andrej Kramaric (ATA)
(2095, 'PE'),                              -- Ivan Perisic (PD)
-- Costa do Marfim
(2099, 'MD'), (2099, 'ZAG'),               -- Wilfried Singo (LD)
(2100, 'ME'), (2100, 'PE'),                -- Ghislain Konan (LE)
(2103, 'LD'),                              -- Odilon Kossounou (ZAG)
(2104, 'VOL'),                             -- Franck Kessié (MC)
(2105, 'MC'), (2105, 'ZAG'),               -- Ibrahim Sangaré (VOL)
(2106, 'MAT'), (2106, 'VOL'),              -- Seko Fofana (MC)
(2107, 'MAT'), (2107, 'VOL'),              -- Christ Inao Oulaï (MC)
(2108, 'MAT'), (2108, 'MD'),               -- Amad Diallo (PD)
(2109, 'PE'),                              -- Yan Diomande (PD)
(2111, 'ATA'),                             -- Nicolas Pépé (PD)
(2112, 'ME'), (2112, 'PD'),                -- Simon Adingra (PE)
-- Suécia
(2115, 'ME'),                              -- Daniel Svensson (LE)
(2116, 'ME'), (2116, 'PE'),                -- Gabriel Gudmundsson (LE)
(2118, 'LD'), (2118, 'LE'),                -- Victor Lindelöf (ZAG)
(2120, 'MAT'), (2120, 'VOL'),              -- Yasin Ayari (MC)
(2121, 'MAT'), (2121, 'VOL'),              -- Lucas Bergvall (MC)
(2122, 'MC'),                              -- Jesper Karlström (VOL)
(2123, 'MAT'), (2123, 'VOL'),              -- Mattias Svanberg (MC)
(2124, 'MC'),                              -- Benjamin Nygren (MAT)
(2127, 'ATA'), (2127, 'PE'),               -- Anthony Elanga (PD)
(2128, 'ATA'), (2128, 'PE'),               -- Alexander Bernhardsson (PD)
-- Uruguai
(2131, 'LE'), (2131, 'MD'),                -- Guillermo Varela (LD)
(2132, 'ME'), (2132, 'ZAG'),               -- Mathías Olivera (LE)
(2133, 'LD'),                              -- Ronald Araújo (ZAG)
(2136, 'MD'),                              -- Federico Valverde (MC)
(2137, 'PD'), (2137, 'PE'),                -- Giorgian de Arrascaeta (MAT)
(2138, 'MC'),                              -- Manuel Ugarte (VOL)
(2139, 'MC'),                              -- Rodrigo Bentancur (VOL)
(2140, 'MAT'), (2140, 'ME'),               -- Nicolás de la Cruz (MC)
(2141, 'MC'), (2141, 'PD'),                -- Rodrigo Zalazar (MAT)
(2142, 'PE'),                              -- Darwin Núñez (ATA)
(2143, 'MAT'), (2143, 'PE'),               -- Agustín Canobbio (PD)
(2144, 'ATA'), (2144, 'PD'),               -- Brian Rodríguez (PE)
-- Suíça
(2147, 'MD'),                              -- Silvan Widmer (LD)
(2148, 'ME'), (2148, 'ZAG'),               -- Ricardo Rodríguez (LE)
(2149, 'LD'), (2149, 'LE'),                -- Manuel Akanji (ZAG)
(2150, 'LD'),                              -- Nico Elvedi (ZAG)
(2151, 'LD'),                              -- Luca Jaquez (ZAG)
(2152, 'MC'),                              -- Granit Xhaka (VOL)
(2153, 'MC'), (2153, 'ZAG'),               -- Denis Zakaria (VOL)
(2154, 'MC'),                              -- Ardon Jashari (VOL)
(2155, 'MAT'), (2155, 'VOL'),              -- Remo Freuler (MC)
(2156, 'ATA'), (2156, 'MC'),               -- Johan Manzambi (MAT)
(2157, 'MD'), (2157, 'PE'),                -- Dan Ndoye (PD)
(2158, 'MAT'), (2158, 'PD'),               -- Rubén Vargas (PE)
(2159, 'PD'),                              -- Breel Embolo (ATA)
(2160, 'ATA'), (2160, 'PD'),               -- Noah Okafor (PE)
-- Turquia
(2163, 'MD'), (2163, 'ZAG'),               -- Zeki Çelik (LD)
(2164, 'LD'),                              -- Ferdi Kadıoğlu (LE)
(2166, 'LE'),                              -- Abdülkerim Bardakcı (ZAG)
(2168, 'MC'),                              -- Hakan Çalhanoğlu (VOL)
(2169, 'MC'), (2169, 'PD'),                -- Arda Güler (MAT)
(2170, 'MAT'), (2170, 'VOL'),              -- Orkun Kökçü (MC)
(2171, 'ATA'), (2171, 'PE'),               -- Can Uzun (MAT)
(2172, 'MC'),                              -- İsmail Yüksek (VOL)
(2173, 'ATA'), (2173, 'PD'),               -- Kenan Yıldız (PE)
(2174, 'ATA'), (2174, 'PD'),               -- Kerem Aktürkoğlu (PE)
(2175, 'ATA'), (2175, 'PD'),               -- Barış Alper Yılmaz (PE)
(2176, 'MAT'), (2176, 'PE'),               -- Yunus Akgün (PD)
-- Japão
(2179, 'MD'), (2179, 'ZAG'),               -- Yukinari Sugawara (LD)
(2180, 'LE'), (2180, 'VOL'),               -- Hiroki Ito (ZAG)
(2181, 'VOL'),                             -- Ko Itakura (ZAG)
(2182, 'LD'), (2182, 'LE'),                -- Takehiro Tomiyasu (ZAG)
(2183, 'VOL'),                             -- Tsuyoshi Watanabe (ZAG)
(2184, 'MAT'),                             -- Daichi Kamada (MC)
(2186, 'MAT'), (2186, 'VOL'),              -- Ao Tanaka (MC)
(2187, 'MAT'), (2187, 'PE'),               -- Takefusa Kubo (PD)
(2188, 'MAT'), (2188, 'MD'),               -- Ritsu Doan (PD)
(2189, 'ATA'),                             -- Daizen Maeda (PE)
(2190, 'ATA'), (2190, 'ME'),               -- Keito Nakamura (PE)
(2192, 'MAT'), (2192, 'PD'),               -- Yuito Suzuki (ATA)
-- Estados Unidos
(2195, 'LE'),                              -- Sergiño Dest (LD)
(2196, 'ME'),                              -- Antonee Robinson (LE)
(2197, 'LD'),                              -- Chris Richards (ZAG)
(2199, 'LE'),                              -- Auston Trusty (ZAG)
(2201, 'MC'), (2201, 'PE'),                -- Malik Tillman (MAT)
(2202, 'MAT'), (2202, 'MD'),               -- Weston McKennie (MC)
(2203, 'PD'), (2203, 'PE'),                -- Giovanni Reyna (MAT)
(2204, 'ATA'), (2204, 'PD'),               -- Brenden Aaronson (MAT)
(2205, 'MAT'), (2205, 'PE'),               -- Christian Pulisic (PD)
(2208, 'PE'),                              -- Álex Zendejas (PD)
-- Áustria
(2212, 'LD'), (2212, 'ME'),                -- Phillipp Mwene (LE)
(2214, 'LE'),                              -- David Alaba (ZAG)
(2215, 'VOL'),                             -- Philipp Lienhart (ZAG)
(2216, 'MAT'), (2216, 'VOL'),              -- Xaver Schlager (MC)
(2217, 'MAT'), (2217, 'ME'),               -- Marcel Sabitzer (MC)
(2218, 'MC'), (2218, 'ZAG'),               -- Nicolas Seiwald (VOL)
(2219, 'MC'), (2219, 'ME'),                -- Romano Schmid (MAT)
(2220, 'MC'), (2220, 'ZAG'),               -- Florian Grillitsch (VOL)
(2221, 'PD'), (2221, 'PE'),                -- Marko Arnautovic (ATA)
(2223, 'MAT'), (2223, 'PE'),               -- Patrick Wimmer (PD)
(2224, 'LE'), (2224, 'PE'),                -- Alexander Prass (ME)
-- Colômbia
(2227, 'MD'), (2227, 'ZAG'),               -- Daniel Muñoz (LD)
(2232, 'MC'),                              -- Richard Ríos (VOL)
(2233, 'PD'), (2233, 'PE'),                -- James Rodríguez (MAT)
(2234, 'MC'), (2234, 'ZAG'),               -- Jefferson Lerma (VOL)
(2235, 'PD'), (2235, 'PE'),                -- Jorge Carrascal (MAT)
(2236, 'MC'),                              -- Kevin Castaño (VOL)
(2238, 'MAT'), (2238, 'PE'),               -- Jhon Arias (PD)
-- México
(2243, 'MD'),                              -- Jorge Sánchez (LD)
(2244, 'PE'),                              -- Jesús Gallardo (LE)
(2245, 'LE'),                              -- Johan Vásquez (ZAG)
(2247, 'LD'), (2247, 'VOL'),               -- Israel Reyes (ZAG)
(2248, 'ZAG'),                             -- Edson Álvarez (VOL)
(2249, 'MAT'),                             -- Álvaro Fidalgo (MC)
(2250, 'ZAG'),                             -- Érik Lira (VOL)
(2251, 'MAT'), (2251, 'ME'),               -- Orbelín Pineda (MC)
(2252, 'VOL'),                             -- Obed Vargas (MC)
(2255, 'ATA'), (2255, 'PD'),               -- Alexis Vega (PE)
(2256, 'PD'), (2256, 'PE'),                -- Julián Quiñones (ATA)
-- Argélia
(2259, 'MD'),                              -- Rafik Belghali (LD)
(2260, 'ME'),                              -- Rayan Aït-Nouri (LE)
(2261, 'LE'),                              -- Ramy Bensebaini (ZAG)
(2262, 'LD'),                              -- Aïssa Mandi (ZAG)
(2264, 'ATA'), (2264, 'MC'),               -- Ibrahim Maza (MAT)
(2265, 'MC'),                              -- Nabil Bentaleb (VOL)
(2266, 'MD'), (2266, 'VOL'),               -- Hicham Boudaoui (MC)
(2267, 'MC'),                              -- Houssem Aouar (MAT)
(2268, 'MC'),                              -- Ramiz Zerrouki (VOL)
(2269, 'PE'),                              -- Amine Gouiri (ATA)
(2270, 'MAT'), (2270, 'PE'),               -- Riyad Mahrez (PD)
(2271, 'ATA'), (2271, 'PD'),               -- Mohamed Amoura (PE)
(2272, 'PE'),                              -- Anis Hadj Moussa (PD)
-- Tchéquia
(2275, 'MD'),                              -- Vladimír Coufal (LD)
(2276, 'ME'), (2276, 'PE'),                -- David Jurásek (LE)
(2277, 'VOL'),                             -- Ladislav Krejci (ZAG)
(2279, 'VOL'),                             -- David Zima (ZAG)
(2280, 'MC'),                              -- Tomáš Souček (VOL)
(2281, 'ATA'), (2281, 'MC'),               -- Pavel Sulc (MAT)
(2282, 'VOL'),                             -- Lukas Cerv (MC)
(2283, 'VOL'),                             -- Michal Sadílek (MC)
(2284, 'PD'),                              -- Patrik Schick (ATA)
(2285, 'MAT'), (2285, 'PD'),               -- Lukas Provod (PE)
(2286, 'PE'),                              -- Adam Hlozek (ATA)
(2288, 'MAT'),                             -- Mojmír Chytil (ATA)
-- Equador
(2291, 'MD'), (2291, 'PD'),                -- Angelo Preciado (LD)
(2292, 'ME'),                              -- Pervis Estupiñán (LE)
(2294, 'LE'),                              -- Piero Hincapié (ZAG)
(2295, 'LD'),                              -- Joel Ordóñez (ZAG)
(2296, 'MC'),                              -- Moisés Caicedo (VOL)
(2297, 'MAT'), (2297, 'VOL'),              -- Alan Franco (MC)
(2298, 'MAT'),                             -- Pedro Vite (MC)
(2299, 'MC'), (2299, 'PD'),                -- Kendry Páez (MAT)
(2300, 'MAT'),                             -- Denil Castillo (MC)
(2301, 'ATA'), (2301, 'PE'),               -- Gonzalo Plata (PD)
(2302, 'PD'), (2302, 'PE'),                -- Enner Valencia (ATA)
(2303, 'PD'),                              -- Nilson Angulo (PE)
(2304, 'ATA'), (2304, 'PE'),               -- Alan Minda (PD)
-- Bósnia e Herzegovina
(2307, 'LE'),                              -- Amar Dedic (LD)
(2309, 'LE'),                              -- Sead Kolasinac (ZAG)
(2311, 'LE'),                              -- Stjepan Radeljic (ZAG)
(2312, 'MC'),                              -- Amir Hadziahmetovic (VOL)
(2313, 'VOL'),                             -- Benjamin Tahirović (MC)
(2314, 'MC'), (2314, 'ZAG'),               -- Ivan Šunjić (VOL)
(2315, 'MAT'), (2315, 'VOL'),              -- Armin Gigovic (MC)
(2316, 'LD'), (2316, 'PD'),                -- Amar Memić (MD)
(2317, 'PD'), (2317, 'PE'),                -- Ermedin Demirovic (ATA)
(2319, 'MAT'), (2319, 'PD'),               -- Kerim Alajbegovic (PE)
-- Escócia
(2323, 'LE'),                              -- Aaron Hickey (LD)
(2324, 'ME'),                              -- Andrew Robertson (LE)
(2325, 'ME'), (2325, 'ZAG'),               -- Kieran Tierney (LE)
(2328, 'LD'), (2328, 'VOL'),               -- John Souttar (ZAG)
(2329, 'MAT'), (2329, 'VOL'),              -- Scott McTominay (MC)
(2330, 'MAT'), (2330, 'VOL'),              -- Lewis Ferguson (MC)
(2331, 'MAT'), (2331, 'MC'),               -- John McGinn (MD)
(2332, 'MD'), (2332, 'VOL'),               -- Ryan Christie (MC)
(2333, 'PD'), (2333, 'PE'),                -- Ché Adams (ATA)
(2334, 'PE'),                              -- Ben Gannon-Doak (PD)
(2335, 'PD'),                              -- Lawrence Shankland (ATA)
-- Paraguai
(2341, 'LE'),                              -- Omar Alderete (ZAG)
(2342, 'LE'),                              -- Júnior Alonso (ZAG)
(2344, 'MAT'), (2344, 'MD'),               -- Diego Gómez (MC)
(2346, 'ATA'), (2346, 'PE'),               -- Julio Enciso (MAT)
(2347, 'PD'), (2347, 'PE'),                -- Mauricio (MAT)
(2348, 'MD'), (2348, 'VOL'),               -- Damián Bobadilla (MC)
(2349, 'MAT'), (2349, 'PE'),               -- Miguel Almirón (PD)
(2350, 'ATA'), (2350, 'PD'),               -- Ramón Sosa (PE)
-- Gana
(2355, 'LE'), (2355, 'MD'),                -- Marvin Senaya (LD)
(2356, 'ME'),                              -- Gideon Mensah (LE)
(2357, 'LD'), (2357, 'LE'),                -- Alidu Seidu (ZAG)
(2358, 'LD'),                              -- Abdul Mumin (ZAG)
(2359, 'LE'),                              -- Jerome Opoku (ZAG)
(2360, 'MC'),                              -- Thomas Partey (VOL)
(2361, 'MC'),                              -- Elisha Owusu (VOL)
(2362, 'PD'), (2362, 'PE'),                -- Augustine Boakye (MAT)
(2363, 'VOL'),                             -- Caleb Yirenkyi (MC)
(2364, 'ATA'), (2364, 'PE'),               -- Antoine Semenyo (PD)
(2365, 'PD'),                              -- Iñaki Williams (ATA)
(2366, 'ATA'), (2366, 'PD'),               -- Kamaldeen Sulemana (PE)
(2367, 'MD'), (2367, 'PE'),                -- Abdul Fatawu (PD)
(2368, 'ATA'), (2368, 'PE'),               -- Ernest Nuamah (PD)
-- República Democrática do Congo
(2371, 'LE'), (2371, 'MD'),                -- Aaron Wan-Bissaka (LD)
(2372, 'ME'),                              -- Arthur Masuaku (LE)
(2374, 'LD'),                              -- Axel Tuanzebe (ZAG)
(2376, 'VOL'),                             -- Noah Sadiki (MC)
(2377, 'MC'),                              -- Ngal'ayel Mukau (VOL)
(2378, 'MC'),                              -- Charles Pickel (VOL)
(2379, 'MAT'), (2379, 'VOL'),              -- Edo Kayembe (MC)
(2380, 'PD'), (2380, 'PE'),                -- Meschack Elia (MAT)
(2381, 'PD'), (2381, 'PE'),                -- Yoane Wissa (ATA)
(2384, 'ATA'), (2384, 'PE'),               -- Théo Bongonda (PD)
-- Canadá
(2387, 'MD'), (2387, 'ZAG'),               -- Alistair Johnston (LD)
(2388, 'ME'), (2388, 'PE'),                -- Alphonso Davies (LE)
(2390, 'LE'),                              -- Derek Cornelius (ZAG)
(2392, 'MAT'), (2392, 'VOL'),              -- Ismaël Koné (MC)
(2393, 'VOL'),                             -- Stephen Eustaquio (MC)
(2395, 'MAT'), (2395, 'ME'),               -- Jonathan Osorio (MC)
(2396, 'MAT'), (2396, 'MD'),               -- Ali Ahmed (ME)
(2398, 'PE'),                              -- Tajon Buchanan (PD)
(2400, 'PE'),                              -- Cyle Larin (ATA)
-- Egito
(2403, 'MD'), (2403, 'ZAG'),               -- Mohamed Hany (LD)
(2404, 'PE'),                              -- Ahmed Fatouh (LE)
(2406, 'VOL'),                             -- Ramy Rabia (ZAG)
(2408, 'MAT'),                             -- Emam Ashour (MC)
(2409, 'MC'),                              -- Marwan Ateya (VOL)
(2410, 'MC'), (2410, 'ZAG'),               -- Hamdy Fathy (VOL)
(2411, 'MC'),                              -- Mohanad Lasheen (VOL)
(2412, 'ATA'),                             -- Mohamed Salah (PD)
(2413, 'PE'),                              -- Omar Marmoush (ATA)
(2414, 'MAT'), (2414, 'PD'),               -- Trezeguet (PE)
(2415, 'PE'),                              -- Zizo (PD)
(2416, 'ATA'), (2416, 'PD'),               -- Ibrahim Adel (PE)
-- Coreia do Sul
(2419, 'LE'), (2419, 'MD'),                -- Young-woo Seol (LD)
(2420, 'LD'), (2420, 'ME'),                -- Tae-seok Lee (LE)
(2423, 'LE'),                              -- Tae-hyeon Kim (ZAG)
(2424, 'PD'), (2424, 'PE'),                -- Kang-in Lee (MAT)
(2425, 'MAT'), (2425, 'VOL'),              -- In-beom Hwang (MC)
(2426, 'MAT'), (2426, 'MD'),               -- Jens Castrop (MC)
(2427, 'ATA'), (2427, 'MC'),               -- Jae-sung Lee (MAT)
(2428, 'MAT'), (2428, 'VOL'),              -- Seung-ho Paik (MC)
(2429, 'ATA'),                             -- Heung-min Son (PE)
(2430, 'PD'), (2430, 'PE'),                -- Hyeon-gyu Oh (ATA)
(2431, 'PD'), (2431, 'PE'),                -- Hee-chan Hwang (ATA)
(2432, 'ATA'), (2432, 'PE'),               -- Hyun-jun Yang (PD)
-- Uzbequistão
(2435, 'LE'), (2435, 'ZAG'),               -- Khozhiakbar Alizhonov (LD)
(2436, 'ME'), (2436, 'ZAG'),               -- Sherzod Nasrullaev (LE)
(2437, 'LD'),                              -- Abdukodir Khusanov (ZAG)
(2438, 'LD'),                              -- Rustam Ashurmatov (ZAG)
(2439, 'VOL'),                             -- Umar Eshmurodov (ZAG)
(2440, 'MAT'), (2440, 'VOL'),              -- Otabek Shukurov (MC)
(2441, 'MAT'), (2441, 'VOL'),              -- Aziz Ganiev (MC)
(2442, 'MC'), (2442, 'ZAG'),               -- Odildzhon Khamrobekov (VOL)
(2443, 'MAT'), (2443, 'VOL'),              -- Akmal Mozgovoy (MC)
(2444, 'PD'), (2444, 'PE'),                -- Jamshid Iskanderov (MAT)
(2445, 'PE'),                              -- Eldor Shomurodov (ATA)
(2446, 'MAT'), (2446, 'PD'),               -- Abbosbek Fayzullaev (PE)
(2447, 'MAT'), (2447, 'PD'),               -- Oston Urunov (PE)
-- Austrália
(2451, 'LE'),                              -- Jacob Italiano (LD)
(2452, 'ME'), (2452, 'PE'),                -- Jordan Bos (LE)
(2454, 'LD'),                              -- Alessandro Circati (ZAG)
(2455, 'LE'),                              -- Cameron Burgess (ZAG)
(2456, 'MC'), (2456, 'ZAG'),               -- Aiden O'Neill (VOL)
(2457, 'MAT'), (2457, 'VOL'),              -- Jackson Irvine (MC)
(2458, 'MAT'),                             -- Connor Metcalfe (MC)
(2459, 'MAT'), (2459, 'MD'),               -- Ajdin Hrustic (MC)
(2460, 'VOL'),                             -- Cammy Devlin (MC)
(2461, 'MAT'),                             -- Cristian Volpato (PD)
(2462, 'ATA'), (2462, 'PD'),               -- Nestory Irankunda (PE)
(2464, 'MAT'), (2464, 'PD'),               -- Mathew Leckie (PE)
-- Cabo Verde
(2467, 'LE'), (2467, 'MD'),                -- Wagner Pina (LD)
(2468, 'LD'),                              -- Sidny Lopes Cabral (LE)
(2470, 'VOL'),                             -- Roberto Lopes (ZAG)
(2471, 'VOL'),                             -- Diney Borges (ZAG)
(2473, 'MAT'), (2473, 'VOL'),              -- Deroy Duarte (MC)
(2474, 'MAT'), (2474, 'VOL'),              -- Jamiro Monteiro (MC)
(2475, 'MC'),                              -- Laros Duarte (VOL)
(2476, 'MAT'), (2476, 'PE'),               -- Telmo Arcanjo (PD)
(2477, 'ATA'), (2477, 'PD'),               -- Jovane Cabral (PE)
(2478, 'ATA'), (2478, 'PE'),               -- Garry Rodrigues (PD)
(2479, 'PD'), (2479, 'PE'),                -- Gilson Benchimol (ATA)
(2480, 'ATA'), (2480, 'PD'),               -- Ryan Mendes (PE)
-- Haiti
(2483, 'LE'), (2483, 'ZAG'),               -- Jean-Kévin Duverne (LD)
(2484, 'MD'),                              -- Carlens Arcus (LD)
(2485, 'ME'),                              -- Martin Expérience (LE)
(2486, 'LE'),                              -- Hannes Delcroix (ZAG)
(2489, 'MAT'), (2489, 'VOL'),              -- Jean-Ricner Bellegarde (MC)
(2490, 'MC'),                              -- Danley Jean Jacques (VOL)
(2491, 'ZAG'),                             -- Carl Sainté (VOL)
(2492, 'PD'), (2492, 'PE'),                -- Wilson Isidor (ATA)
(2493, 'ATA'), (2493, 'PE'),               -- Josué Casimir (PD)
(2495, 'PE'),                              -- Duckens Nazon (ATA)
(2496, 'ATA'), (2496, 'PE'),               -- Louicius Deedson (PD)
-- Tunísia
(2499, 'MD'), (2499, 'ZAG'),               -- Yan Valery (LD)
(2500, 'LD'), (2500, 'ME'),                -- Ali Abdi (LE)
(2502, 'LD'),                              -- Dylan Bronn (ZAG)
(2504, 'MC'),                              -- Ellyes Skhiri (VOL)
(2505, 'MC'), (2505, 'ZAG'),               -- Rani Khedira (VOL)
(2506, 'MC'),                              -- Hannibal (MAT)
(2508, 'MAT'), (2508, 'VOL'),              -- Mohamed Belhadj Mahmoud (MC)
(2509, 'PD'),                              -- Elias Achouri (PE)
(2510, 'PD'),                              -- Sebastian Tounekti (PE)
(2511, 'MAT'), (2511, 'PD'),               -- Ismaël Gharbi (PE)
(2512, 'PE'),                              -- Hazem Mastouri (ATA)
-- África do Sul
(2515, 'MD'),                              -- Khuliso Mudau (LD)
(2516, 'ME'), (2516, 'PE'),                -- Aubrey Modiba (LE)
(2518, 'LD'),                              -- Nkosinathi Sibisi (ZAG)
(2520, 'MC'),                              -- Teboho Mokoena (VOL)
(2521, 'MAT'),                             -- Thalente Mbatha (MC)
(2522, 'MAT'),                             -- Jayden Adams (MC)
(2523, 'MAT'), (2523, 'VOL'),              -- Yaya Sithole (MC)
(2525, 'MAT'), (2525, 'PD'),               -- Relebohile Mofokeng (PE)
(2526, 'MAT'), (2526, 'PD'),               -- Oswin Appollis (PE)
(2527, 'PD'), (2527, 'PE'),                -- Iqraam Rayners (ATA)
(2528, 'MAT'), (2528, 'PD'),               -- Themba Zwane (PE)
-- Nova Zelândia
(2531, 'ZAG'),                             -- Tim Payne (LD)
(2532, 'ME'),                              -- Liberato Cacace (LE)
(2533, 'LD'),                              -- Tyler Bindon (ZAG)
(2535, 'LD'),                              -- Michael Boxall (ZAG)
(2536, 'MC'),                              -- Joe Bell (VOL)
(2537, 'MC'),                              -- Marko Stamenić (VOL)
(2538, 'PD'), (2538, 'PE'),                -- Elijah Just (MAT)
(2539, 'PD'), (2539, 'PE'),                -- Callum McCowatt (MAT)
(2540, 'MC'),                              -- Ryan Thomas (VOL)
(2542, 'ATA'), (2542, 'PE'),               -- Jesse Randall (PD)
(2543, 'MAT'), (2543, 'PE'),               -- Ben Waine (ATA)
(2544, 'MAT'), (2544, 'PD'),               -- Kosta Barbarouses (ATA)
-- Panamá
(2547, 'MD'), (2547, 'ZAG'),               -- Amir Murillo (LD)
(2550, 'LE'),                              -- Andrés Andrade (ZAG)
(2551, 'VOL'),                             -- Fidel Escobar (ZAG)
(2552, 'MAT'), (2552, 'VOL'),              -- Adalberto Carrasquilla (MC)
(2553, 'MC'),                              -- Aníbal Godoy (VOL)
(2554, 'MC'),                              -- Cristian Martínez (VOL)
(2555, 'MC'), (2555, 'ZAG'),               -- Carlos Harvey (VOL)
(2556, 'PD'),                              -- José Luis Rodríguez (PE)
(2557, 'ATA'),                             -- Ismael Díaz (PE)
(2558, 'PE'),                              -- Yoel Bárcenas (PD)
(2560, 'PD'),                              -- Cecilio Waterman (ATA)
-- Irã
(2563, 'MD'), (2563, 'PD'),                -- Ramin Rezaeian (LD)
(2564, 'PD'),                              -- Arya Yousefi (LD)
(2565, 'ME'), (2565, 'PE'),                -- Milad Mohammadi (LE)
(2567, 'LD'), (2567, 'LE'),                -- Shoja Khalilzadeh (ZAG)
(2568, 'MC'), (2568, 'ZAG'),               -- Saeed Ezatolahi (VOL)
(2569, 'ATA'), (2569, 'PE'),               -- Saman Ghoddos (MAT)
(2570, 'ATA'), (2570, 'PE'),               -- Amirhossein Hosseinzadeh (MAT)
(2571, 'MC'), (2571, 'ZAG'),               -- Mohammad Ghorbani (VOL)
(2572, 'PE'),                              -- Mehdi Taremi (ATA)
(2573, 'ATA'), (2573, 'PD'),               -- Mehdi Ghayedi (PE)
(2574, 'MAT'), (2574, 'PE'),               -- Alireza Jahanbakhsh (PD)
(2575, 'ATA'), (2575, 'PD'),               -- Mohammad Mohebi (PE)
(2576, 'PD'), (2576, 'PE'),                -- Ali Alipour (ATA)
-- Curaçao
(2579, 'LE'),                              -- Shurandy Sambo (LD)
(2580, 'LD'), (2580, 'ZAG'),               -- Sherel Floranus (LE)
(2582, 'VOL'),                             -- Riechedly Bazoer (ZAG)
(2583, 'LE'),                              -- Deveron Fonville (ZAG)
(2584, 'MAT'), (2584, 'VOL'),              -- Juninho Bacuna (MC)
(2585, 'PD'), (2585, 'PE'),                -- Tahith Chong (MAT)
(2587, 'MC'),                              -- Kevin Felida (VOL)
(2588, 'ATA'), (2588, 'PE'),               -- Sontje Hansen (PD)
(2589, 'MAT'), (2589, 'PD'),               -- Jeremy Antonisse (PE)
(2590, 'PD'), (2590, 'PE'),                -- Jürgen Locadia (ATA)
(2591, 'MAT'), (2591, 'PD'),               -- Jearl Margaritha (PE)
(2592, 'MAT'), (2592, 'PE'),               -- Brandley Kuwas (PD)
-- Jordânia
(2595, 'MD'),                              -- Ehsan Haddad (LD)
(2596, 'ME'), (2596, 'PE'),                -- Mohannad Abu Taha (LE)
(2599, 'VOL'),                             -- Saed Al-Rousan (ZAG)
(2600, 'MC'),                              -- Nizar Al-Rashdan (VOL)
(2601, 'VOL'),                             -- Noor Al-Rawabdeh (MC)
(2602, 'MAT'),                             -- Amer Jamous (MC)
(2603, 'MAT'), (2603, 'VOL'),              -- Ibrahim Saadeh (MC)
(2604, 'MD'), (2604, 'PE'),                -- Mousa Al-Tamari (PD)
(2605, 'PD'), (2605, 'PE'),                -- Ali Olwan (ATA)
(2606, 'PE'),                              -- Mohammad Abu Zrayq (PD)
(2607, 'MAT'), (2607, 'ME'),               -- Mahmoud Al-Mardi (PE)
(2608, 'PD'),                              -- Odeh Fakhoury (PE)
-- Arábia Saudita
(2611, 'MD'),                              -- Saud Abdulhamid (LD)
(2612, 'MD'), (2612, 'PD'),                -- Ali Majrashi (LD)
(2613, 'ME'),                              -- Moteb Al-Harbi (LE)
(2615, 'LD'),                              -- Abdulelah Al-Amri (ZAG)
(2616, 'VOL'),                             -- Ali Lajami (ZAG)
(2617, 'MAT'), (2617, 'VOL'),              -- Musab Al-Juwayr (MC)
(2618, 'MAT'), (2618, 'VOL'),              -- Mohamed Kanno (MC)
(2619, 'VOL'),                             -- Nasser Al-Dawsari (MC)
(2620, 'MC'),                              -- Abdullah Al-Khaibari (VOL)
(2621, 'MAT'), (2621, 'PD'),               -- Salem Al-Dawsari (PE)
(2622, 'PD'), (2622, 'PE'),                -- Feras Al-Buraikan (ATA)
(2624, 'ATA'), (2624, 'MAT'),              -- Sultan Mandash (PD)
-- Catar
(2627, 'ZAG'),                             -- Pedro Miguel (LD)
(2628, 'PE'),                              -- Homam Al-Amin (LE)
(2629, 'VOL'),                             -- Boualem Khoukhi (ZAG)
(2630, 'LE'),                              -- Lucas Mendes (ZAG)
(2631, 'VOL'),                             -- Issa Laye (ZAG)
(2632, 'MC'),                              -- Assim Madibo (VOL)
(2633, 'MC'), (2633, 'ZAG'),               -- Karim Boudiaf (VOL)
(2634, 'MAT'), (2634, 'VOL'),              -- Abdulaziz Hatim (MC)
(2635, 'MC'),                              -- Ahmed Fathi (VOL)
(2636, 'ATA'),                             -- Akram Afif (PE)
(2637, 'PD'), (2637, 'PE'),                -- Almoez Ali (ATA)
(2638, 'MAT'), (2638, 'PD'),               -- Edmílson Junior (PE)
(2639, 'MAT'), (2639, 'PE'),               -- Hassan Al-Haydos (PD)
(2640, 'PD'), (2640, 'PE'),                -- Ahmed Alaaeldin (ATA)
-- Iraque
(2644, 'ME'),                              -- Merchas Doski (LE)
(2645, 'LE'), (2645, 'VOL'),               -- Akam Hashem (ZAG)
(2646, 'LE'),                              -- Zaid Tahseen (ZAG)
(2647, 'LD'), (2647, 'VOL'),               -- Frans Putros (ZAG)
(2648, 'MC'),                              -- Amir Al-Ammari (VOL)
(2649, 'VOL'),                             -- Aimar Sher (MC)
(2650, 'MAT'), (2650, 'VOL'),              -- Zidane Iqbal (MC)
(2652, 'PD'), (2652, 'PE'),                -- Ali Al-Hamadi (ATA)
(2655, 'MAT'), (2655, 'PD'),               -- Marko Farji (PE)
(2656, 'MAT'), (2656, 'PE');               -- Ibrahim Bayesh (PD)

-- ---------------------------------------------------------------------
-- REGRA DE RARIDADE (a mesma esta em php/includes/funcoes.php)
--   forca >= 96 .......... Prime (a melhor: craques historicos)
--   forca entre 85 e 95 .. Lendario
--   forca entre 78 e 84 .. Epico
--   forca entre 73 e 77 .. Raro
--   forca abaixo de 73 ... Comum
-- ---------------------------------------------------------------------
UPDATE jogadores SET raridade = CASE
    WHEN forca_geral >= 96 THEN 'Prime'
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
-- Os pacotes de liga, a Libertadores e a Champions sorteiam jogadores de
-- CLUBES (o elenco inicial nao sai em pacote): os de liga trazem o elenco
-- inteiro; a Libertadores, over 69 ou mais; a Champions, over 75 ou mais.
-- A Copa do Mundo sorteia os convocados das selecoes da Copa de 2026 e o
-- Prime, os jogadores dos Times Especiais (times historicos, como o Brasil 2002).
-- A chance de cada jogador sair depende da faixa do over dele
-- (ate 74, 75-79, 80-84, 85-89, 90+) e fica em php/includes/config.php
-- (BILHETES_PACOTE); a tela da loja mostra a chance de cada faixa.
INSERT INTO pacotes_loja (id_pacote, nome_pacote, custo_moedas, raridade_contida, quantidade_jogadores) VALUES
(1, 'Brasileirão',      60, 'Todos', 3),
(2, 'Libertadores',     90, 'Times da Libertadores 2026', 3),
(3, 'Premier League',   120, 'Todos', 3),
(4, 'Champions League', 180, 'Over 75+', 3),
(5, 'Copa do Mundo',    250, 'Seleções da Copa 2026', 3),
(6, 'LaLiga',           120, 'Todos', 3),
(7, 'Serie A',          120, 'Todos', 3),
(8, 'Bundesliga',       120, 'Todos', 3),
(9, 'Ligue 1',          120, 'Todos', 3),
(10, 'Prime',           600, 'Times Especiais', 3);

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

-- Libertadores: os 32 clubes da fase de grupos da Libertadores 2026 (6
-- brasileiros e 26 de outros paises sul-americanos), so jogadores com over 69
-- ou mais. A chance de cada faixa fica em BILHETES_PACOTE (config.php).
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 2, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real AND t.tipo = 'Clube'
WHERE t.nome_time IN (
        'Flamengo', 'Palmeiras', 'Fluminense', 'Corinthians', 'Cruzeiro',
        'Mirassol', 'Boca Juniors', 'Estudiantes', 'Rosario Central',
        'Independiente Rivadavia', 'Lanús', 'Platense',
        'Independiente del Valle', 'Peñarol', 'Cerro Porteño', 'Libertad',
        'LDU Quito', 'Nacional', 'Universidad Católica',
        'Barcelona de Guayaquil', 'Junior Barranquilla', 'Universitario',
        'Independiente Medellín', 'Sporting Cristal', 'Coquimbo Unido',
        'Deportes Tolima', 'Independiente Santa Fe', 'Bolívar', 'Cusco',
        'Deportivo La Guaira', 'Universidad Central', 'Always Ready')
  AND j.forca_geral >= 69;

-- Champions League: so os clubes do jogo que disputam a Champions 2026/27
-- (lista do Transfermarkt; os outros participantes nao estao cadastrados)
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 4, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real AND t.tipo = 'Clube'
WHERE t.nome_time IN (
        'Manchester City', 'Arsenal', 'Liverpool', 'Manchester United', 'Aston Villa',
        'Real Madrid', 'Barcelona', 'Atlético de Madrid', 'Villarreal', 'Real Betis',
        'Inter de Milão', 'Napoli', 'Roma', 'Como',
        'Bayern de Munique', 'Borussia Dortmund', 'RB Leipzig', 'Stuttgart',
        'PSG', 'Lille', 'Lens')
  AND j.forca_geral >= 75;

-- Copa do Mundo: convocados das selecoes da Copa de 2026 (liga Selecoes),
-- de qualquer over
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 5, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real AND t.tipo = 'Selecao'
JOIN ligas l       ON l.id_liga = t.id_liga
WHERE l.nome_liga = 'Seleções';

-- Prime: jogadores dos Times Especiais (times historicos, como o Brasil 2002)
INSERT INTO pacotes_jogadores (id_pacote, id_jogador)
SELECT 10, j.id_jogador
FROM jogadores j
JOIN times_reais t ON t.id_time_real = j.id_time_real
JOIN ligas l       ON l.id_liga = t.id_liga
WHERE l.nome_liga = 'Times Especiais';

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
