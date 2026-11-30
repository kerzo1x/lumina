# Lumina

Шейдерный мод для VulkanMod: тени (каскады), AO и контактные тени, godrays, bloom, экспозиция, свои шейдеры
ландшафта и сущностей. Minecraft 1.21.11 + VulkanMod 0.6.8 (`libs/VulkanMod-0.6.8+1.21.11.jar`), Java 21, маппинги
Mojang. Профайлер и оптимизации — соседний репозиторий `~/Документы/kerzo1x-mod` (kprof, kopt).
Разработка идёт на Linux (CachyOS, Mesa, Intel Arc A750), раньше шла на Windows: скрипты должны работать на обоих.
Это рабочая копия (`git@github.com:kerzo1x/lumina.git`); `~/Документы/VulkanShader` — старая копия без git, не трогать.

## Сборка и запуск

- `./gradlew build` — jar в `build/libs/`. Dev-запуски (`runDevClient`) jar не пересобирают: перед копированием
  jar в `prodmods/` или в игру — `./gradlew build`.
- `./gradlew runDevClient -PluminaScript=$PWD/devscripts/<сцена>.txt -PluminaNewWorld=VTest -PluminaSeed=2026` —
  сцена в новом мире, команды сцен описаны в `src/dev/java/dev/lumina/dev/DevScript.java` и в README.
- Игровой инстанс: `~/.local/share/ModrinthApp/profiles/with VulkanMod/mods`.

## Правила

1. **Vulkan по спецификации.** Любое изменение рендера — прогон `-Pvalidation` и `-Pvalidation=sync`
   на `devscripts/vk_check.txt` (и на сцене, которая трогает изменённое). Новых VUID и `SYNC-HAZARD` быть не должно.
   После правок шейдеров и размеров буферов — ещё `-Pvalidation=gpuav`. Подробности и список известных ошибок
   VulkanMod — `docs/VULKAN.md`.
2. **Depth/stencil в шейдер — только через `DepthView`** (вид с `VK_IMAGE_ASPECT_DEPTH_BIT`). Вид VulkanMod покрывает
   глубину и трафарет и в дескрипторе запрещён — именно это роняло игру на Mesa.
3. **Время жизни GPU-ресурсов.** В полёте до 3 кадров. Не писать в ресурс, который может читать прошлый кадр;
   свои Vulkan-объекты удалять через `MemoryManager.getInstance().addFrameOp(...)`. Пайплайны VulkanMod кэширует
   по объекту прохода — проходы не пересоздавать на ресайз (`RenderTarget`).
4. Проверять картинку скриншотами сцены (`shot`) до и после, производительность — `bench`.
5. Комментарии в коде и коммиты — по-английски, в стиле истории (`Adaptive quality: ...`). Документы — как в README.
6. Не завязываться на Windows (`natives-windows`, `pwd -W` и т.п.).
7. Коммитить и пушить в `main` самостоятельно, когда кусок работы собран и проверен (`./gradlew build`, валидация). Незаконченное — не пушить.
