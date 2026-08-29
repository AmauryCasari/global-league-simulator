/* =====================================================================
   CAMPO INTERATIVO DA ESCALACAO
   Usado em duas telas: "Gerenciar Time" no Modo Meu Time (Figuras 26 a
   28) e "Escalacao" no Modo Mundo (Figura 19).
   O que este arquivo faz:
   1) desenha os 11 lugares do campo conforme o esquema tatico;
   2) ao clicar num lugar, abre o painel lateral com os jogadores da
      colecao/elenco que servem para aquela posicao;
   3) ao escolher um jogador, coloca ele naquele lugar;
   4) monta a lista de titulares e preenche o campo escondido que o
      formulario "Confirmar" envia para o PHP.

   As variaveis VAGAS, COLECAO, COMPATIVEIS, ESCALACAO_INICIAL e COR_TIME
   vem do PHP (json_encode) na propria pagina que carrega este arquivo.
   No Modo Mundo a COLECAO e o elenco do time real escolhido; no Modo Meu
   Time sao as cartas do usuario. O resto da logica e igual nos dois.
   ===================================================================== */

/* escalacao[vaga] = id do jogador (ou null se a vaga estiver vazia) */
let escalacao = VAGAS.map(function (vaga, indice) {
    const salvo = ESCALACAO_INICIAL[indice];
    return salvo ? Number(salvo) : null;
});

let vagaAberta = null;   // qual vaga o painel lateral esta editando

// Elementos da tela
const areaCampo     = document.getElementById('area-campo');
const listaTitulares = document.getElementById('lista-titulares');
const resumo        = document.getElementById('resumo-escalacao');
const campoTitulares = document.getElementById('campo-titulares');
const painel        = document.getElementById('painel-jogadores');
const painelTitulo  = document.getElementById('painel-titulo');
const painelSub     = document.getElementById('painel-subtitulo');
const painelLista   = document.getElementById('painel-lista');

/* Acha um jogador da colecao pelo id */
function acharJogador(id) {
    return COLECAO.find(function (j) { return j.id === id; }) || null;
}

/* Encurta o nome para caber embaixo da camisa: "Rodrigo Garro" -> "R. Garro" */
function nomeCurto(nome) {
    const partes = nome.trim().split(/\s+/);
    if (partes.length === 1) { return partes[0]; }
    return partes[0].charAt(0) + '. ' + partes[partes.length - 1];
}

/* Over que o jogador realmente tem NA VAGA em que for escalado.
   E a mesma regra do forcaNaPosicao() do PHP -- os numeros do desconto
   vem de la (constante PENALIDADES), para nao existirem duas versoes. */
function forcaNaPosicao(forca, posicaoJogador, posicaoVaga, posicoesSecundarias) {
    posicoesSecundarias = posicoesSecundarias || [];

    // Na posicao certa (natural ou secundaria) o over e o total, sem desconto
    if (posicaoJogador === posicaoVaga || posicoesSecundarias.indexOf(posicaoVaga) !== -1) {
        return forca;
    }
    // goleiro na linha (ou jogador de linha no gol): o pior caso
    if (posicaoJogador === 'GOL' || posicaoVaga === 'GOL') {
        return Math.max(PENALIDADES.minima, forca - PENALIDADES.goleiro);
    }

    const aceitas   = COMPATIVEIS[posicaoVaga] || [];
    const distancia = aceitas.indexOf(posicaoJogador);
    const desconto  = (distancia === -1 || PENALIDADES.porDistancia[distancia] === undefined)
        ? PENALIDADES.incompativel
        : PENALIDADES.porDistancia[distancia];

    return Math.max(PENALIDADES.minima, forca - desconto);
}

/* Quanto o jogador perde de over se for escalado naquela vaga (0 = nada) */
function perdaNaVaga(jogador, vaga) {
    return jogador.forca - forcaNaPosicao(jogador.forca, jogador.posicao, vaga.pos, jogador.posicoesSecundarias);
}

/* ------------------------------------------------------------------
   1) DESENHA O CAMPO
   ------------------------------------------------------------------ */
function desenharCampo() {
    let html = '<div class="campo">'
             + '<div class="area-gol baixo"></div>'
             + '<div class="area-gol cima"></div>';

    VAGAS.forEach(function (vaga, indice) {
        const jogador = acharJogador(escalacao[indice]);
        const vazia   = (jogador === null);

        // Na camisa vai o over JA descontado, se ele estiver fora de posicao
        const perda = vazia ? 0 : perdaNaVaga(jogador, vaga);
        const forcaNaVaga = vazia ? 0 : (jogador.forca - perda);

        html += '<button type="button" class="jogador-campo' + (vazia ? ' vazio' : '')
              + (perda > 0 ? ' fora-posicao' : '') + '"'
              + ' style="left:' + vaga.x + '%; top:' + vaga.y + '%"'
              + (perda > 0 ? ' title="' + jogador.posicao + ' jogando de ' + vaga.pos
                             + ': -' + perda + ' de over"' : '')
              + ' data-vaga="' + indice + '">'
              + '<span class="camisa"' + (vazia ? '' : ' style="background:' + COR_TIME + '"') + '>'
              + (vazia ? '+' : forcaNaVaga)
              + '</span>'
              + '<span class="rotulo">' + (vazia ? 'Escolher' : nomeCurto(jogador.nome)) + '</span>'
              + '<span class="rotulo rotulo-pos">' + (indice + 1) + ' &middot; ' + vaga.pos + '</span>'
              + '</button>';
    });

    html += '</div>';
    areaCampo.innerHTML = html;

    // liga o clique de cada posicao
    areaCampo.querySelectorAll('.jogador-campo').forEach(function (botao) {
        botao.addEventListener('click', function () {
            abrirPainel(Number(botao.dataset.vaga));
        });
    });
}

/* ------------------------------------------------------------------
   2) LISTA DE TITULARES E CAMPO ESCONDIDO DO FORMULARIO
   ------------------------------------------------------------------ */
function atualizarLista() {
    let html = '';
    let soma = 0;
    let preenchidas = 0;

    VAGAS.forEach(function (vaga, indice) {
        const jogador = acharJogador(escalacao[indice]);

        let celulaForca = '—';

        if (jogador) {
            const perda = perdaNaVaga(jogador, vaga);
            const forcaNaVaga = jogador.forca - perda;

            // A media do time usa a forca ja descontada, igual a simulacao
            soma += forcaNaVaga;
            preenchidas++;

            celulaForca = (perda === 0)
                ? String(forcaNaVaga)
                : '<span class="forca-caiu" title="' + jogador.posicao + ' jogando de '
                  + vaga.pos + '">' + forcaNaVaga
                  + ' <small class="forca-queda">&minus;' + perda + '</small></span>';
        }

        html += '<li>'
              + '<span><span class="lp">' + (indice + 1) + ' &middot; ' + vaga.pos + '</span>'
              + (jogador ? jogador.nome : '<em style="color:var(--texto-fraco)">vaga livre</em>')
              + '</span>'
              + '<span>' + celulaForca + '</span>'
              + '</li>';
    });

    listaTitulares.innerHTML = html;

    const media = preenchidas > 0 ? Math.round(soma / preenchidas) : 0;
    resumo.innerHTML = preenchidas + ' de 11 titulares escalados'
                     + (preenchidas > 0 ? ' &middot; força média: <strong style="color:var(--azul-claro)">'
                        + media + '</strong>' : '');

    // O PHP recebe os ids separados por virgula, na ordem das vagas
    campoTitulares.value = escalacao.map(function (id) { return id === null ? 0 : id; }).join(',');

    // So deixa confirmar com os 11 escalados
    const botao = document.getElementById('botao-confirmar');
    botao.disabled = (preenchidas < 11);
    botao.classList.toggle('botao-desativado', preenchidas < 11);
    botao.textContent = (preenchidas < 11)
        ? 'Escale os 11 titulares'
        : (botao.dataset.rotulo || 'Confirmar');
}

/* ------------------------------------------------------------------
   3) PAINEL LATERAL COM OS JOGADORES DISPONIVEIS
   ------------------------------------------------------------------ */
function abrirPainel(indiceVaga) {
    vagaAberta = indiceVaga;
    const vaga = VAGAS[indiceVaga];

    painelTitulo.textContent = 'Vaga ' + (indiceVaga + 1) + ' — ' + vaga.pos;

    // ids ja usados em OUTRAS vagas (um jogador nao pode jogar em dois lugares)
    const usados = escalacao.filter(function (id, i) {
        return id !== null && i !== indiceVaga;
    });

    /* Ordena: primeiro quem perde menos over jogando nessa vaga (posicao
       natural ou secundaria empatam em 1o lugar, com perda 0), e dentro de
       cada grupo o mais forte primeiro. */
    const disponiveis = COLECAO
        .filter(function (j) { return usados.indexOf(j.id) === -1; })
        .map(function (j) { return { jogador: j, perda: perdaNaVaga(j, vaga) }; })
        .sort(function (a, b) {
            if (a.perda !== b.perda) { return a.perda - b.perda; }
            return b.jogador.forca - a.jogador.forca;
        });

    painelSub.textContent = disponiveis.length + ' jogador(es) disponível(is). '
                          + 'O número mostrado já é o over que ele teria NESTA vaga — '
                          + 'quem joga fora da posição rende menos.';

    let html = '';

    // Botao para esvaziar a vaga
    if (escalacao[indiceVaga] !== null) {
        html += '<button type="button" class="opcao-jogador" data-id="0">'
              + '<span class="of">&times;</span>'
              + '<span><strong>Tirar do time</strong><br>'
              + '<span class="op">deixa a vaga livre</span></span>'
              + '</button>';
    }

    disponiveis.forEach(function (item) {
        const j = item.jogador;
        const escolhido = (escalacao[indiceVaga] === j.id);

        // Quanto ele valeria NESTA vaga
        const perda = perdaNaVaga(j, vaga);
        const forcaNaVaga = j.forca - perda;

        html += '<button type="button" class="opcao-jogador ' + classeRaridade(j.raridade)
              + (escolhido ? ' escolhido' : '') + (perda > 0 ? ' fora-posicao' : '')
              + '" data-id="' + j.id + '">'
              + '<span class="of">' + forcaNaVaga + '</span>'
              + '<span><strong>' + j.nome + '</strong><br>'
              + '<span class="op">' + j.posicao + ' &middot; ' + j.raridade + ' &middot; ' + j.clube
              + ((j.posicoesSecundarias && j.posicoesSecundarias.length)
                    ? ' &middot; tb. joga: ' + j.posicoesSecundarias.join('/')
                    : '')
              + (perda > 0
                    ? '<br><span class="op-queda">fora de posição: '
                      + j.forca + ' &rarr; ' + forcaNaVaga + ' (&minus;' + perda + ')</span>'
                    : '')
              + '</span></span>'
              + '</button>';
    });

    if (disponiveis.length === 0) {
        html += '<p class="subtitulo">Nenhum jogador disponível. Compre pacotes na loja.</p>';
    }

    painelLista.innerHTML = html;

    // liga o clique de cada opcao
    painelLista.querySelectorAll('.opcao-jogador').forEach(function (botao) {
        botao.addEventListener('click', function () {
            const id = Number(botao.dataset.id);
            escalacao[vagaAberta] = (id === 0) ? null : id;
            fecharPainel();
            desenharCampo();
            atualizarLista();
        });
    });

    painel.classList.add('aberto');
}

function fecharPainel() {
    painel.classList.remove('aberto');
    vagaAberta = null;
}

function classeRaridade(raridade) {
    return 'r-' + String(raridade).toLowerCase();
}

// Fecha o painel pelo "x" ou pela tecla Esc
document.getElementById('fechar-painel').addEventListener('click', fecharPainel);
document.addEventListener('keydown', function (evento) {
    if (evento.key === 'Escape') { fecharPainel(); }
});

/* ------------------------------------------------------------------
   Desenha tudo pela primeira vez
   ------------------------------------------------------------------ */
desenharCampo();
atualizarLista();
