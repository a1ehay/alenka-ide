browser.runtime.onInstalled.addListener(() => {
  browser.contextMenus.create({
    id: "refineWithLocalAI",
    title: "✨ Улучшить через локальную ИИ (Qwen 7B)",
    contexts: ["selection"]
  });
});

browser.contextMenus.onClicked.addListener(async (info, tab) => {
  if (info.menuItemId === "refineWithLocalAI") {
    const selectedText = info.selectionText;

    try {
      const response = await fetch('http://localhost:11434/api/generate', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model: 'qwen2.5:7b', // <-- Ваша мощная модель
          prompt: `Ты профессиональный редактор и senior-разработчик. Улучши, исправь ошибки, оптимизируй и дообработай следующий текст/код. Верни ТОЛЬКО готовый результат без лишних комментариев, пояснений и markdown-оберток, если это не код:\n\n${selectedText}`,
          stream: false,
          options: {
            num_ctx: 4096 // Жестко ограничиваем контекст, чтобы влезть в 8GB VRAM и не терять скорость
          }
        })
      });

      if (!response.ok) {
        throw new Error(`HTTP ${response.status}`);
      }

      const data = await response.json();
      const refinedText = data.response.trim();

      await browser.tabs.sendMessage(tab.id, {
        action: "pasteText",
        text: refinedText
      });

    } catch (error) {
      console.error("Ошибка:", error);
      browser.notifications.create({
        type: "basic",
        title: "Local AI Refiner",
        message: "Ошибка связи с Ollama. Проверьте, что она запущена и использует GPU."
      });
    }
  }
});