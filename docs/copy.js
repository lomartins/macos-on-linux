'use strict';

for (const button of document.querySelectorAll('[data-copy]')) {
  const code = document.getElementById(button.dataset.copy);
  if (!code) continue;
  button.hidden = false;
  button.addEventListener('click', async () => {
    const status = button.closest('.command').querySelector('[role="status"]');
    status.textContent = '';
    try {
      await navigator.clipboard.writeText(code.textContent);
      status.textContent = 'Comandos copiados.';
    } catch {
      const selection = window.getSelection();
      const range = document.createRange();
      range.selectNodeContents(code);
      selection.removeAllRanges();
      selection.addRange(range);
      status.textContent = 'Cópia automática indisponível. Copie o texto selecionado (Ctrl+C ou ⌘C).';
    }
  });
}
