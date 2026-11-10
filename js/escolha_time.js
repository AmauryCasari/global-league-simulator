/* =====================================================================
   ESCOLHA DE TIME / ADVERSARIO (Figuras 17 e 18)
   O que este arquivo faz:
   0) o filtro de liga mostra so os times da liga escolhida;
   1) quando o usuario clica no quadrado de um time, marca ele como
      escolhido e guarda o id no campo escondido do formulario;
   2) mostra, abaixo da grade, o cartao do time: escudo, nome, estrelas e
      forca de ataque / meio / defesa e um campinho com a escalacao base;
   3) na tela do adversario, mostra tambem o cartao do time do usuario ao
      lado, e o botao de confirmar fica embaixo dos dois.
   As variaveis TIMES e MEU_TIME vem do PHP (json_encode) na propria pagina.
   ===================================================================== */

const tiles      = document.querySelectorAll('.tile-time');
const campoId    = document.getElementById('id_time_real');
const painelTime = document.getElementById('painel-time');
const cartaoMeu  = document.getElementById('cartao-meu');       // so existe na tela do adversario
const btnConfirmar = document.getElementById('btn-confirmar');   // idem: botao fora do cartao
const botoesLiga = document.querySelectorAll('.liga');            // filtro de liga
const gradesLiga = document.querySelectorAll('.grade-times');
const painelInicial = painelTime.innerHTML;                      // conteudo de antes de escolher alguem

/* esc() e corDoNumero() vem de js/geral.js */

/* Caminho do escudo: arquivo local ("escudos/flamengo.webp") ou URL completa
   da internet ("https://..."), igual a funcao caminhoEscudo() do PHP. */
function caminhoEscudo(valor) {
    valor = String(valor || '').trim();
    if (valor === '') { return 'img/escudo_padrao.webp'; }
    if (valor.indexOf('http://') === 0 || valor.indexOf('https://') === 0) { return valor; }
    return 'img/' + valor;
}

/* Cinco estrelas: as cheias ficam por cima das vazias, cortadas na largura
   certa (4.5 estrelas = 90%), assim a meia estrela sai de graca. */
const ESTRELA = '<svg viewBox="0 0 24 24" aria-hidden="true">'
              + '<path d="M12 2.6l2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4l-5.9 3.2 1.2-6.5L2.5 9.5l6.6-.9z"/></svg>';

function estrelasHtml(quantas) {
    return '<span class="estrelas" role="img" aria-label="' + quantas + ' de 5 estrelas">'
         + '<span class="estrelas-vazias">' + ESTRELA.repeat(5) + '</span>'
         + '<span class="estrelas-cheias" style="width:' + (quantas / 5 * 100) + '%">' + ESTRELA.repeat(5) + '</span>'
         + '</span>';
}

/* Um dos tres numeros do cartao (ATA, MEI, DEF) */
function numeroHtml(rotulo, valor) {
    return '<div class="cartao-time-numero"><span>' + rotulo + '</span><strong>' + esc(valor) + '</strong></div>';
}

/* Campinho deitado com a escalacao base do time: o gol fica na esquerda e o
   ataque na direita. Cada jogador e uma bolinha com o over e o nome curto. */
function campinhoHtml(time) {
    const cor = time.cor_principal || '#C9962F';
    let html = '<div class="mini-campo">'
             + '<span class="mini-area mini-area-esq"></span><span class="mini-area mini-area-dir"></span>'
             + '<span class="mini-campo-esquema">' + esc(time.esquema) + '</span>';

    time.titulares.forEach(function (j) {
        html += '<div class="mini-jogador" style="left:' + j.x + '%;top:' + j.y + '%">'
              + '<span class="mini-camisa" style="background:' + esc(cor) + ';color:' + corDoNumero(cor) + '">' + esc(j.f) + '</span>'
              + '<span class="mini-nome">' + esc(j.n) + '</span>'
              + '</div>';
    });

    return html + '</div>';
}

/* Monta o cartao de um time. "etiqueta" (ex.: "Seu time") e opcional, e o
   botao de confirmar so entra no cartao quando nao ha botao fora dele. */
function cartaoHtml(time, etiqueta) {
    const subtitulo = time.tipo === 'Selecao' ? 'Seleção' : time.pais_origem;

    return (etiqueta ? '<div class="cartao-time-etiqueta">' + esc(etiqueta) + '</div>' : '')
        + '<img class="cartao-time-escudo" src="' + esc(caminhoEscudo(time.escudo)) + '" alt="Escudo"'
        + ' referrerpolicy="no-referrer" onerror="this.style.visibility=\'hidden\'">'
        + '<div class="cartao-time-nome">' + esc(time.nome_time) + '</div>'
        + '<div class="cartao-time-pais">' + esc(subtitulo) + '</div>'
        + estrelasHtml(time.estrelas)
        + '<div class="cartao-time-numeros">'
        +   numeroHtml('Ataque', time.ata)
        +   numeroHtml('Meio',   time.mei)
        +   numeroHtml('Defesa', time.def)
        + '</div>'
        + campinhoHtml(time)
        + (btnConfirmar ? '' : '<button type="submit" class="botao botao-largo">Confirmar</button>');
}

/* Desenha o cartao do time escolhido */
function mostrarTime(id) {
    const time = TIMES.find(function (t) { return String(t.id_time_real) === String(id); });
    if (!time) { return; }

    painelTime.innerHTML = cartaoHtml(time, btnConfirmar ? 'Adversário' : '');
    painelTime.classList.remove('cartao-time-vazio');
    painelTime.hidden = false;

    if (btnConfirmar) { btnConfirmar.disabled = false; }
}

/* Marca o quadrado clicado e mostra o cartao dele */
function escolherTime(tile) {
    tiles.forEach(function (outro) {
        const ativo = outro === tile;
        outro.classList.toggle('selecionado', ativo);
        outro.setAttribute('aria-pressed', ativo ? 'true' : 'false');
    });

    campoId.value = tile.dataset.id;
    mostrarTime(tile.dataset.id);
    painelTime.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

tiles.forEach(function (tile) {
    tile.addEventListener('click', function () { escolherTime(tile); });
});

/* Filtro de liga: mostra so os times da liga escolhida e limpa a escolha anterior
   (o cartao de um time de outra liga nao fica sobrando na tela). */
function limparEscolha() {
    tiles.forEach(function (tile) {
        tile.classList.remove('selecionado');
        tile.setAttribute('aria-pressed', 'false');
    });
    campoId.value = '';

    if (btnConfirmar) {
        // tela do adversario: o cartao volta a ser o espaco vazio com o "?"
        painelTime.innerHTML = painelInicial;
        painelTime.classList.add('cartao-time-vazio');
        btnConfirmar.disabled = true;
    } else {
        painelTime.hidden = true;
        painelTime.innerHTML = '';
    }
}

function mostrarLiga(chave) {
    botoesLiga.forEach(function (botao) {
        const ativa = botao.dataset.liga === chave;
        botao.classList.toggle('ativa', ativa);
        botao.setAttribute('aria-pressed', ativa ? 'true' : 'false');
    });
    gradesLiga.forEach(function (grade) {
        grade.hidden = (grade.dataset.liga !== chave);
    });
    limparEscolha();
}

botoesLiga.forEach(function (botao) {
    botao.addEventListener('click', function () {
        if (!botao.classList.contains('ativa')) { mostrarLiga(botao.dataset.liga); }
    });
});

// Tela do adversario: o cartao do time do usuario ja aparece desde o comeco
if (cartaoMeu && MEU_TIME) {
    cartaoMeu.innerHTML = cartaoHtml(MEU_TIME, 'Seu time');
}
