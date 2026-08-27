browser.runtime.onMessage.addListener((request, sender, sendResponse) => {
  if (request.action === "pasteText") {
    insertTextIntoActiveElement(request.text);
  }
});

function insertTextIntoActiveElement(text) {
  const activeEl = document.activeElement;
  if (!activeEl) return;

  if (activeEl.tagName === 'INPUT' || activeEl.tagName === 'TEXTAREA') {
    const start = activeEl.selectionStart ?? 0;
    const end = activeEl.selectionEnd ?? activeEl.value.length;
    activeEl.setRangeText(text, start, end, 'end');
    activeEl.dispatchEvent(new Event('input', { bubbles: true }));
    return;
  }

  if (activeEl.isContentEditable) {
    const selection = window.getSelection();
    if (selection.rangeCount > 0) {
      const range = selection.getRangeAt(0);
      range.deleteContents();
      range.insertNode(document.createTextNode(text));
      range.collapse(false);
      selection.removeAllRanges();
      selection.addRange(range);
    } else {
      activeEl.innerText = text;
    }
    activeEl.dispatchEvent(new Event('input', { bubbles: true }));
    return;
  }

  navigator.clipboard.writeText(text).then(() => {
    document.execCommand('insertText', false, text);
  }).catch(err => {
    console.error('Не удалось вставить текст', err);
  });
}