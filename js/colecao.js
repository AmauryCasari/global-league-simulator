/* =====================================================================
   FILTRO DA COLECAO POR POSICAO (Figura 22 / RF8)
   Nao recarrega a pagina: apenas esconde as cartas que nao sao da
   posicao escolhida.
   ===================================================================== */

const botoesFiltro = document.querySelectorAll('#filtros-posicao .filtro');
const cartasColecao = document.querySelectorAll('#grade-colecao .carta');
const contador = document.getElementById('contador-filtro');

/* Aplica o filtro escolhido */
function aplicarFiltro(posicao) {
    let visiveis = 0;

    cartasColecao.forEach(function (carta) {
        const combina = (posicao === 'todas' || carta.dataset.posicao === posicao);
        carta.style.display = combina ? '' : 'none';
        if (combina) { visiveis++; }
    });

    if (contador) {
        contador.textContent = 'Mostrando ' + visiveis + ' carta(s)'
            + (posicao === 'todas' ? '.' : ' na posição ' + posicao + '.');
    }
}

// Liga o clique de cada botao de filtro
botoesFiltro.forEach(function (botao) {
    botao.addEventListener('click', function () {
        // marca so o botao clicado como ativo
        botoesFiltro.forEach(function (b) { b.classList.remove('ativo'); });
        botao.classList.add('ativo');

        aplicarFiltro(botao.dataset.posicao);
    });
});

// Comeca mostrando todas
aplicarFiltro('todas');
