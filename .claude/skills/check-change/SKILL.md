---
name: check-change
description: Проверка изменения в Lumina перед коммитом — сборка, Vulkan validation, скриншоты до/после, замер. Использовать после любой правки шейдеров или проходов.
---

# Проверка изменения Lumina

1. `./gradlew build`.
2. Снимки «до» сохранить в scratchpad до правки (`devscripts/run.sh shade ...` — смотреть `CLAUDE.md` и `devscripts/`).
3. `VVL=core` и `VVL=sync` на `devscripts/vk_check.txt` — новых `VUID-*`/`SYNC-HAZARD-*` нет (`docs/VULKAN.md`).
   Depth/stencil в шейдер — только через `DepthView` (одна глубина).
4. Тени и свет — тестовая карта kerzo1x-mod (`~/Документы/kerzo1x-mod/docs/TESTMAP.md`, снимки `tm_hall`,
   `tm_shadows`, `tm_city`) с этой сборкой Lumina в `prodmods/`.
5. Замер `bench` до/после, стоя и в движении.
6. Проверка на других GPU (NVIDIA, встройка Intel) — когда пользователь на той машине; на NVIDIA шейдеры пока сломаны.
7. Коммит (`Area: what changed`, по-английски) и пуш, если всё прошло.
