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
    foto_perfil    VARCHAR(255)  NOT NULL DEFAULT 'avatar.png',
    saldo_moedas   INT           NOT NULL DEFAULT 100,
    data_cadastro  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_usuario),
    -- e-mail unico atende a pre-condicao do RF1 ("nao pode existir cadastro
    -- anterior com o mesmo e-mail") mesmo se dois cadastros chegarem juntos
    UNIQUE KEY uk_usuario_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- TABELA: times_reais  (sem FK)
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
    -- O "Base Global" (elenco que todo usuario ganha ao se cadastrar) fica
    -- com 0 aqui, para nao aparecer na lista de times do Modo Mundo.
    disponivel_mundo TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (id_time_real)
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
    escudo          VARCHAR(255)  NOT NULL DEFAULT 'escudo_padrao.svg',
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
(2, 'Milan',       'https://www.ogol.com.br/img/logos/equipas_a_data/5356_logo__20260720120416.png', 'Italia'),
(3, 'Sao Paulo',   'https://upload.wikimedia.org/wikipedia/commons/4/4b/S%C3%A3o_Paulo_Futebol_Clube.png?utm_source=pt.wikipedia.org&utm_campaign=index&utm_content=original', 'Brasil'),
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
(1, 'Rodrigo Garro',     'MC',  80),
(1, 'Breno Bidon',       'MC',  77),
(1, 'Matheus Pereira',   'MC',  73),
(1, 'Andre Carrillo',    'MC',  75),
(1, 'Vitinho',           'PE',  69),
(1, 'Memphis Depay',     'ATA', 83),
(1, 'Yuri Alberto',      'ATA', 80),
(1, 'Pedro Raul',        'ATA', 73),
(1, 'Matheus Donelli',   'GOL', 69);

-- ---- Milan (Italia) --------------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(2, 'Mike Maignan',      'GOL', 87),
(2, 'A. Saelemaekers',   'LD',  78),
(2, 'Fikayo Tomori',     'ZAG', 79),
(2, 'Matteo Gabbia',     'ZAG', 78),
(2, 'Pervis Estupinan',  'LE',  77),
(2, 'Youssouf Fofana',   'VOL', 79),
(2, 'Ismael Bennacer',   'VOL', 78),
(2, 'Adrien Rabiot',     'MC',  84),
(2, 'R. Loftus-Cheek',   'MC',  78),
(2, 'Christian Pulisic', 'PD',  84),
(2, 'Samuel Chukwueze',  'PD',  77),
(2, 'Rafael Leao',       'PE',  83),
(2, 'C. Nkunku',         'ATA', 79),
(2, 'Goncalo Ramos',     'ATA', 78),
(2, 'Santiago Gimenez',  'ATA', 77),
(2, 'P. Terracciano',    'GOL', 76);

-- ---- Sao Paulo (Brasil) ---------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(3, 'Rafael',            'GOL', 74),
(3, 'Wendell',           'LD',  75),
(3, 'Alan Franco',       'ZAG', 76),
(3, 'Rafael Toloi',      'ZAG', 73),
(3, 'Enzo Diaz',         'LE',  75),
(3, 'Danielzinho',       'VOL', 73),
(3, 'Marcos Antonio',    'MC',  77),
(3, 'Damian Bobadilla',  'MC',  75),
(3, 'Gonzalo Tapia',     'PD',  73),
(3, 'Calleri',           'ATA', 76),
(3, 'Ferreirinha',       'PE',  76),
(3, 'Carlos Coronel',    'GOL', 72),
(3, 'Cedric Soares',     'LD',  71),
(3, 'Robert Arboleda',   'ZAG', 74),
(3, 'Artur',             'PD',  73),
(3, 'Luciano',           'ATA', 75);

-- ---- Barcelona (Espanha) --------------------------------------------
INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(4, 'Joan Garcia',       'GOL', 86),
(4, 'Jules Kounde',      'LD',  86),
(4, 'Pau Cubarsi',       'ZAG', 85),
(4, 'Eric Garcia',       'ZAG', 84),
(4, 'Alejandro Balde',   'LE',  84),
(4, 'Frenkie de Jong',   'VOL', 86),
(4, 'Pedri',             'MC',  90),
(4, 'Dani Olmo',         'MC',  85),
(4, 'Lamine Yamal',      'PD',  90),
(4, 'Ferran Torres',     'ATA', 84),
(4, 'Raphinha',          'PE',  89),
(4, 'Szczesny',          'GOL', 84),
(4, 'Ronald Araujo',     'ZAG', 82),
(4, 'Gavi',              'MC',  84),
(4, 'Fermin Lopez',      'MC',  84),
(4, 'Anthony Gordon',    'PE',  83);

-- ---- Base Global: elenco inicial que todo usuario novo ganha ---------
-- Sao jogadores ficticios, de forca modesta (63 a 73), so para o jogador
-- conseguir montar um time e jogar assim que se cadastra, sem precisar
-- comprar pacotes antes.
--   * disponivel_mundo = 0  -> nao aparece na escolha de times do Modo Mundo
--   * pais_origem = 'Inicial' -> nao entra em nenhum pacote da loja
--     (os pacotes filtram por Brasil/Italia/Espanha, ou por forca alta)
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem, disponivel_mundo) VALUES
(5, 'Base Global', 'escudo_padrao.svg', 'Inicial', 0);

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(5, 'Ubiratan Alves',    'GOL', 68),
(5, 'Nilso Barreto',     'GOL', 63),
(5, 'Cleiton Mafra',     'LD',  69),
(5, 'Jandir Sequeira',   'LE',  68),
(5, 'Decio Marangoni',   'ZAG', 70),
(5, 'Valter Pontes',     'ZAG', 68),
(5, 'Aristides Fao',     'ZAG', 65),
(5, 'Tarcisio Bueno',    'VOL', 73),
(5, 'Edmar Cavalli',     'VOL', 66),
(5, 'Higino Salvatti',   'MC',  73),
(5, 'Wandeco Prates',    'MC',  70),
(5, 'Osmar Trindade',    'MC',  66),
(5, 'Juvenal Braga',     'PD',  73),
(5, 'Sidnei Vasques',    'PE',  69),
(5, 'Rogerio Manchini',  'ATA', 73),
(5, 'Bady Correa',       'ATA', 67);

-- ---- Santos (Brasil) -------------------------------------------------
-- Entra depois do Base Global (id 5) de proposito: assim os ids dos
-- jogadores acima nao mudam e as posicoes secundarias continuam certas.
INSERT INTO times_reais (id_time_real, nome_time, escudo, pais_origem) VALUES
(6, 'Santos', 'https://upload.wikimedia.org/wikipedia/commons/0/0e/Santos_Futebol_Clube_logo_%28with_stars_and_crown%29.png', 'Brasil');

INSERT INTO jogadores (id_time_real, nome, posicao, forca_geral) VALUES
(6, 'Gabriel Brazao',    'GOL', 76),
(6, 'Diogenes',          'GOL', 71),
(6, 'Rodinei',           'LD',  76),
(6, 'Luan Peres',        'ZAG', 76),
(6, 'Lucas Verissimo',   'ZAG', 78),
(6, 'Gustavo Henrique',  'ZAG', 74),
(6, 'Escobar',           'LE',  72),
(6, 'Gabriel Menino',    'VOL', 75),
(6, 'Arthur',            'MC',  76),
(6, 'Joao Schmidt',      'MC',  74),
(6, 'Gabriel Bontempo',  'MC',  72),
(6, 'Rollheiser',        'PD',  75),
(6, 'Neymar',            'PE',  82),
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
(7, 'Danilo', 'LD', 81),
(7, 'Alex Sandro', 'LE', 78),
(7, 'Marquinhos', 'ZAG', 87),
(7, 'Gabriel Magalhães', 'ZAG', 86),
(7, 'Bremer', 'ZAG', 84),
(7, 'Casemiro', 'VOL', 83),
(7, 'Éderson', 'VOL', 82),
(7, 'Bruno Guimarães', 'MC', 85),
(7, 'Lucas Paquetá', 'MC', 84),
(7, 'Vini Jr.', 'PE', 91),
(7, 'Neymar Jr', 'PE', 86),
(7, 'Gabriel Martinelli', 'PE', 84),
(7, 'Raphinha', 'PD', 85),
(7, 'Endrick', 'ATA', 83);

-- Posicoes secundarias (achadas pelo nome, sem depender de ids)
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 7 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 7 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 7 AND nome = 'Danilo';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 7 AND nome = 'Alex Sandro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 7 AND nome = 'Alex Sandro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LD' FROM jogadores WHERE id_time_real = 7 AND nome = 'Marquinhos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 7 AND nome = 'Marquinhos';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'LE' FROM jogadores WHERE id_time_real = 7 AND nome = 'Gabriel Magalhães';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ZAG' FROM jogadores WHERE id_time_real = 7 AND nome = 'Casemiro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 7 AND nome = 'Casemiro';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 7 AND nome = 'Éderson';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 7 AND nome = 'Bruno Guimarães';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 7 AND nome = 'Lucas Paquetá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'VOL' FROM jogadores WHERE id_time_real = 7 AND nome = 'Lucas Paquetá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 7 AND nome = 'Lucas Paquetá';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 7 AND nome = 'Vini Jr.';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 7 AND nome = 'Vini Jr.';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 7 AND nome = 'Neymar Jr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 7 AND nome = 'Neymar Jr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 7 AND nome = 'Neymar Jr';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 7 AND nome = 'Gabriel Martinelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 7 AND nome = 'Gabriel Martinelli';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 7 AND nome = 'Raphinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'MC' FROM jogadores WHERE id_time_real = 7 AND nome = 'Raphinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'ATA' FROM jogadores WHERE id_time_real = 7 AND nome = 'Raphinha';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PD' FROM jogadores WHERE id_time_real = 7 AND nome = 'Endrick';
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao)
SELECT id_jogador, 'PE' FROM jogadores WHERE id_time_real = 7 AND nome = 'Endrick';

-- ---------------------------------------------------------------------
-- POSICOES SECUNDARIAS -- so em alguns jogadores versateis, para
-- demonstrar o recurso (a maioria do elenco continua sem nenhuma).
-- ids seguem a ordem de insercao acima: 1-16 Corinthians, 17-32 Milan,
-- 33-48 Sao Paulo, 49-64 Barcelona, 65-80 Base Global, 81-96 Santos.
-- ---------------------------------------------------------------------
INSERT INTO jogador_posicoes_secundarias (id_jogador, posicao) VALUES
(2,  'LE'),                            -- Matheuzinho (LD) tambem joga de lateral esquerdo
(6,  'ZAG'), (6,  'MC'),               -- Raniele (VOL) tambem cobre a zaga e o meio
(8,  'PE'),  (8,  'PD'),               -- Rodrigo Garro (MC) tambem joga aberto pelos lados
(12, 'PD'),                            -- Vitinho (PE) tambem joga do outro lado
(18, 'PD'), (18, 'MC'),                -- Saelemaekers (LD) versatil, joga de ponta e de meia
(21, 'LD'),                            -- Estupinan (LE) tambem joga de lateral direito
(23, 'MC'),                            -- Bennacer (VOL) tambem joga de meia
(26, 'PE'), (26, 'ATA'), (26, 'MC'),   -- Pulisic (PD) o mais versatil do elenco
(28, 'PD'), (28, 'ATA'),               -- Rafael Leao (PE) tambem joga do outro lado e centralizado
(34, 'LE'),                            -- Wendell (LD) tambem joga de lateral esquerdo
(39, 'VOL'),                           -- Marcos Antonio (MC) tambem joga de volante
(43, 'PD'), (43, 'MC'),                -- Ferreirinha (PE) tambem joga do outro lado e centralizado
(50, 'ZAG'),                           -- Jules Kounde (LD) formado como zagueiro
(54, 'MC'),                            -- Frenkie de Jong (VOL) tambem joga de meia
(57, 'PE'), (57, 'ATA'),               -- Lamine Yamal (PD) tambem joga do outro lado e centralizado
(59, 'PD'), (59, 'ATA'),               -- Raphinha (PE) tambem joga do outro lado e centralizado
(63, 'PD'), (63, 'ATA'),               -- Fermin Lopez (MC) tambem joga aberto e centralizado
(72, 'ZAG'), (72, 'MC'),               -- Tarcisio Bueno (VOL) tambem cobre a zaga e o meio
(74, 'PD'), (74, 'PE'),                -- Higino Salvatti (MC) tambem joga aberto pelos lados
(83, 'PD'),                            -- Rodinei (LD) lateral que tambem joga de ponta
(85, 'VOL'),                           -- Lucas Verissimo (ZAG) tambem joga de volante
(88, 'MC'), (88, 'ZAG'),               -- Gabriel Menino (VOL) tambem joga de meia e na zaga
(89, 'VOL'),                           -- Arthur (MC) tambem joga de volante
(91, 'PE'), (91, 'PD'),                -- Gabriel Bontempo (MC) tambem joga aberto pelos lados
(92, 'PE'), (92, 'MC'),                -- Rollheiser (PD) tambem joga do outro lado e de meia
(93, 'PD'), (93, 'ATA'), (93, 'MC'),   -- Neymar (PE) o mais versatil do elenco
(94, 'MC'), (94, 'PD'),                -- Thaciano (ATA) tambem joga de meia e de ponta
(95, 'PE'), (95, 'PD');                -- Everton Cebolinha (ATA) tambem joga aberto pelos lados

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
INSERT INTO pacotes_loja (id_pacote, nome_pacote, custo_moedas, raridade_contida, quantidade_jogadores) VALUES
(1, 'Brasileirao',      20, 'Comum e Raro',   3),
(2, 'Libertadores',     30, 'Raro',           3),
(3, 'Premier League',   40, 'Raro e Epico',   4),
(4, 'Champions League', 50, 'Epico',          4),
(5, 'Copa do Mundo',    70, 'Lendario',       5);

-- Vincula quais cartas podem sair de cada pacote.
-- Usamos INSERT ... SELECT para nao precisar digitar centenas de linhas.

-- Pacote 1 (Brasileirao): jogadores brasileiros Comuns e Raros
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
WHERE t.tipo = 'Clube' AND t.pais_origem IN ('Italia', 'Espanha') AND j.raridade IN ('Raro', 'Epico');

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
-- FIM
-- =====================================================================
