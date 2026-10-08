/* =====================================================================
   ESCOLHA DE TIME / ADVERSARIO (Figuras 17 e 18)
   O que este arquivo faz:
   1) quando o usuario clica no quadrado de um time, marca ele como
      escolhido e guarda o id no campo escondido do formulario;
   2) mostra, abaixo da grade, o escudo, o nome, o pais e o elenco do time,
      com o botao de confirmar.
   As variaveis TIMES e ELENCOS vem do PHP (json_encode) na propria pagina.
   ===================================================================== */

const tiles      = document.querySelectorAll('.tile-time');
const campoId    = document.getElementById('id_time_real');
const painelTime = document.getElementById('painel-time');

/* Evita que um nome com "<" ou "&" quebre o HTML montado abaixo */
function esc(texto) {
    const div = document.createElement('div');
    div.textContent = String(texto);
    return div.innerHTML;
}

/* Cor da borda da carta conforme a raridade */
function classeRaridade(raridade) {
    return 'r-' + String(raridade).toLowerCase();
}

/* Caminho do escudo: arquivo local ("milan.svg") ou URL completa da
   internet ("https://..."), igual a funcao caminhoEscudo() do PHP. */
function caminhoEscudo(valor) {
    valor = String(valor || '').trim();
    if (valor === '') { return 'img/escudo_padrao.svg'; }
    if (valor.indexOf('http://') === 0 || valor.indexOf('https://') === 0) { return valor; }
    return 'img/' + valor;
}

/* Desenha o painel com escudo, nome, pais e elenco do time escolhido */
function mostrarTime(id) {
    const time = TIMES.find(function (t) { return String(t.id_time_real) === String(id); });
    if (!time) { return; }

    const elenco = ELENCOS[id] || [];
    const pais   = time.tipo === 'Selecao' ? 'Seleção' : time.pais_origem;

    // Cabecalho: escudo + nome + pais + forca, e o botao de confirmar do lado
    let html = '<div class="painel-time-topo">'
             + '<img src="' + esc(caminhoEscudo(time.escudo)) + '" alt="Escudo" referrerpolicy="no-referrer"'
             + ' onerror="this.style.visibility=\'hidden\'">'
             + '<div class="painel-time-info">'
             + '<div class="painel-time-nome">' + esc(time.nome_time) + '</div>'
             + '<div class="painel-time-pais">' + esc(pais) + '</div>'
             + '<div class="painel-time-forca">Força do elenco: ' + esc(time.nivel_forca) + '</div>'
             + '</div>'
             + '<button type="submit" class="botao">Confirmar</button>'
             + '</div>';

    // Elenco em formato de cartas
    html += '<h3>Elenco (' + elenco.length + ' jogadores)</h3><div class="grade-cartas">';

    elenco.forEach(function (j) {
        html += '<div class="carta ' + classeRaridade(j.raridade) + '">'
              + '<span class="selo">' + esc(j.raridade) + '</span>'
              + '<div class="forca">' + esc(j.forca) + '</div>'
              + '<div class="nome">' + esc(j.nome) + '</div>'
              + '<div class="pos">' + esc(j.posicao) + '</div>'
              + '</div>';
    });

    html += '</div>';
    painelTime.innerHTML = html;
    painelTime.hidden = false;
}

/* Marca o quadrado clicado e mostra o time dele */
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
