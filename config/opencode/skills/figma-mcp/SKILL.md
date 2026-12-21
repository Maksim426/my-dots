---
name: Figma MCP Workflow
description: Работа с Figma через MCP-сервер (tools.figma.*) в Code Mode. Загружать при создании/правке дизайна, компонентов, прототипов, чтении макетов.
---

# Figma MCP Workflow

## Обязательная последовательность
1. Если есть `fileKey` (из ссылки `figma.com/design/:fileKey/...`) → `tools.figma.create_session({ fileKey, description })`, получить `sessionId`.
2. Передавать `sessionId` во все последующие вызовы (get_metadata, use_figma, get_screenshot…).
3. Перед `use_figma` прочитать обязательный скил через MCP-ресурс:
   `tools.opencode.read_mcp_resource({ server: "figma", uri: "skill://figma/figma-use/SKILL.md" })`.
   Для компонентов/библиотек также `skill://figma/figma-generate-library/SKILL.md`.
4. `skillNames: "resource:figma-use,resource:figma-generate-library"` в вызовах `use_figma`.
5. Новый файл: `tools.figma.create_new_file({ fileName, planKey, editorType: "design" })` (`planKey` из `whoami`, например `team::...`).

## use_figma: правила Plugin API
- Код исполняется как тело программы: `return ...` для результата, никаких IIFE/closePlugin/console.log.
- Цвета 0–1 (`{r,g,b}` без `a` для paint).
- Шрифты: `await figma.loadFontAsync(...)` до правки текста; стили проверять через `listAvailableFontsAsync()`.
- Смена страницы: `await figma.setCurrentPageAsync(page)` максимум один раз за вызов.
- Возвращать все созданные/изменённые node ID.
- auto-layout для контейнеров: `figma.createAutoLayout(...)`.
- Переменные: `figma.variables.createVariableCollection`, scopes явно, привязка через `setBoundVariableForPaint`.

## Реакции прототипа (проверено на практике)
`node.setReactionsAsync([...])`, реакция:
```js
{ trigger: { type: "ON_HOVER" }, actions: [{ type: "NODE", destinationId, navigation: "CHANGE_TO",
  transition: { type: "SMART_ANIMATE", easing: { type: "EASE_OUT" }, duration: 0.3 },
  resetVideoPosition: false, preserveScrollPosition: false }] }
```
- Валидные триггеры: `ON_CLICK`, `ON_HOVER`, `ON_PRESS`, `ON_DRAG`, `ON_MEDIA_END`, `AFTER_TIMEOUT` (+timeout), `MOUSE_ENTER|MOUSE_LEAVE|MOUSE_UP|MOUSE_DOWN` (+ обязательный `delay`), `ON_KEY_DOWN`, `ON_MEDIA_HIT`.
- `navigate BACK`: `{ trigger: { type: "MOUSE_LEAVE", delay: 0 }, actions: [{ type: "BACK" }] }`.
- `CHANGE_TO` обратно на исходный вариант отклоняется («destination may not be reachable») из инстанса; на уровне вариантов компонента (`COMPONENT`) взаимные CHANGE_TO работают.
- Hover в редакторе Figma не работает никогда — проверять только в презентации (▶).

## Прочее
- Скриншоты: `tools.figma.get_screenshot({ fileKey, nodeId, sessionId })` или `await node.screenshot()` внутри use_figma.
- Ссылка на файл отдаётся пользователю как `https://www.figma.com/design/<fileKey>`.
- Для Journal нужен публичный доступ: Share → Anyone with the link → can view (через API не меняется).
