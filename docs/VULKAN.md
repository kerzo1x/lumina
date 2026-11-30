# Vulkan: проверка по спецификации

Драйвер Intel на Windows прощает многое из того, что спецификация Vulkan запрещает. Драйвер Mesa на Linux
(и AMD, NVIDIA, следующая версия драйвера Intel) — нет: неопределённое поведение там падает или вешает GPU.
Поэтому рендер-код проверяется **validation layers**, а не тем, «работает ли на моей машине».

## Как запускать

Нужен пакет `vulkan-validation-layers` (Arch/CachyOS) или Vulkan SDK (Windows).

```bash
./gradlew runDevClient -Pvalidation       -PluminaScript=$PWD/devscripts/vk_check.txt -PluminaNewWorld=VTest -PluminaSeed=2026
./gradlew runDevClient -Pvalidation=sync  ...   # + синхронизация: гонки, пропущенные барьеры
./gradlew runDevClient -Pvalidation=gpuav ...   # + GPU-AV: выход за границы в шейдерах и draw
VVL=core devscripts/run.sh vk_check prod        # то же для собранного jar с модами из prodmods/
```

- Отчёт: `run/vvl.log` (или `run-prod/vvl.log` для `prod`), `run.sh` в конце печатает сводку по VUID.
- `VVL_BREAK=1` — остановиться на первой ошибке (игра падает по SIGTRAP).
- `VVL_KNOWN=0` — показать и известные ошибки VulkanMod (по умолчанию заглушены, см. ниже).
- `-PvalidationBreak` / `VVL_BREAK=1` — то же для `./gradlew` и `run.sh` (`gradle/validation.gradle`, `devscripts/vvl-env.sh`).
  Для `prodClient` у Loom нет способа задать окружение, поэтому только через `run.sh`.
- `vk_check.txt`: полдень, закат, поворот камеры — все проходы Lumina с тенями.

## CI

`.github/workflows/ci.yml`: сборка с тестами, затем `devscripts/ci-validate.sh core` и `sync` — игра на lavapipe
(программный Vulkan) в Xvfb проходит `vk_check.txt` под validation layers. Падает на любой новой ошибке,
крэше или если сцена не дошла до конца; логи — в артефактах. Локально так же:
`VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a devscripts/ci-validate.sh` (пакеты
`vulkan-swrast xorg-server-xvfb`). Библиотеки из `libs/` CI качает сам, с проверкой хеша (`devscripts/fetch-libs.sh`).

## Правило

Перед коммитом, который трогает рендер (буферы, текстуры, пайплайны, проходы, дескрипторы, шейдеры), — прогон
`VVL=core` и `VVL=sync` на `vk_check` (и на сцене, которая трогает изменённое: `devscripts/*.txt`). Новых VUID и `SYNC-HAZARD` быть не должно.
GPU-AV — после изменений в шейдерах, индексах, размерах буферов.

## Частые ошибки (что уже ловили)

| Ошибка | Почему падает | Как правильно |
|---|---|---|
| Сэмплинг depth/stencil-изображения через вид с `DEPTH\|STENCIL` (`VUID-VkDescriptorImageInfo-imageView-01976`) | Mesa читает дескриптор неверно и падает в `vkUpdateDescriptorSets` — в любой следующей отрисовке, не в нашей | Отдельный вид только с `VK_IMAGE_ASPECT_DEPTH_BIT` (`dev.lumina.render.DepthView`) |
| Перезапись буфера, который читает кадр в полёте (`SYNC-HAZARD-WRITE-AFTER-READ`) | GPU читает наполовину новые данные, мусор или зависание | Кольцо из буферов по числу кадров в полёте (`GpuHolograms` — 4) или новый буфер + `close()` старого |
| Освобождение ресурса, который ещё в полёте | use-after-free на GPU | `GpuBuffer.close()` в VulkanMod откладывает освобождение сам (`MemoryManager.addToFreeable`); свои `VkImageView` и т.п. — через `MemoryManager.addFrameOp` |

## Известные ошибки самого VulkanMod 0.6.8

Есть и без наших модов (проверено прогоном без kopt/Lumina). Заглушены в `devscripts/vvl-env.sh`.
Чинить — upstream или нашим mixin, если начнут мешать.

| VUID | Где |
|---|---|
| `VkRenderingInfo-pNext-06079/06080` | генерация мипов атласа 2048: `renderArea` всего изображения при рисовании в уровень 1+ |
| `VkImageMemoryBarrier-oldLayout-01212`, `vkCmdCopyImageToBuffer-srcImage-00186` | скриншот (и иконка мира) копирует swapchain без `TRANSFER_SRC` |
| `UNASSIGNED-non-acquired-swapchain-image-used` | там же, вне кадра, без семафора acquire |
| `SYNC-HAZARD-WRITE-AFTER-PRESENT` | переход swapchain-изображения с `srcStage = BOTTOM_OF_PIPE` без ожидания present |
| `vkCmdSetScissor-x-00595` | отрицательный scissor, когда элемент GUI выходит за верх экрана (переворот Y без обрезки) |
| `vkCmdDrawIndexed-None-08617` | line width не задаётся заново после смены пайплайна (линии, обводка блока) |
| `VkDrawIndexedIndirectCommand-firstInstance-00554` | indirect-отрисовка ландшафта с `firstInstance != 0` без фичи `drawIndirectFirstInstance` |
| `vkDestroyDevice-device-05137` | при выходе не освобождаются буферы (безвредно) |
| `WARNING-Shader-OutputNotConsumed` | предупреждение производительности в шейдерах VulkanMod/vanilla |
