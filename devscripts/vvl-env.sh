# Sourced by run.sh. Turns on Vulkan validation for the game the run starts (dev or prod), from environment:
#   VVL=core|sync|gpuav   which checks, see gradle/validation.gradle
#   VVL_BREAK=1           stop at the first error (SIGTRAP, the JVM writes hs_err_pid*.log with the Java frames)
#   VVL_KNOWN=0           also report the known VulkanMod errors listed below (muted by default)
# The report goes to $RUN/vvl.log. prodClient has no way to set the environment from Gradle, the child process
# inherits it from here.
if [ -n "${VVL:-}" ]; then
    export VK_LOADER_LAYERS_ENABLE="*validation"
    export VK_KHRONOS_VALIDATION_REPORT_FLAGS="error,warn,perf"
    export VK_KHRONOS_VALIDATION_LOG_FILENAME="$(pwd)/$RUN/vvl.log"
    export VK_KHRONOS_VALIDATION_DUPLICATE_MESSAGE_LIMIT=3
    export VK_KHRONOS_VALIDATION_DEBUG_ACTION="VK_DBG_LAYER_ACTION_LOG_MSG${VVL_BREAK:+,VK_DBG_LAYER_ACTION_BREAK}"
    # Errors in VulkanMod 0.6.8 itself, not in our mods (see docs/VULKAN.md): muted so a new error stands out
    if [ "${VVL_KNOWN:-}" != 0 ]; then
        export VK_KHRONOS_VALIDATION_MESSAGE_ID_FILTER="VUID-VkRenderingInfo-pNext-06079,VUID-VkRenderingInfo-pNext-06080,VUID-VkImageMemoryBarrier-oldLayout-01212,VUID-vkCmdCopyImageToBuffer-srcImage-00186,UNASSIGNED-non-acquired-swapchain-image-used,VUID-vkDestroyDevice-device-05137,VUID-vkCmdSetScissor-x-00595,VUID-vkCmdDrawIndexed-None-08617,SYNC-HAZARD-WRITE-AFTER-PRESENT,VUID-VkDrawIndexedIndirectCommand-firstInstance-00554,WARNING-Shader-OutputNotConsumed"
    fi
    case "$VVL" in
        sync) export VK_KHRONOS_VALIDATION_VALIDATE_SYNC=true ;;
        gpuav) export VK_KHRONOS_VALIDATION_GPUAV_ENABLE=true ;;
        core|1|true) ;;
        *) echo "VVL=$VVL: use core, sync or gpuav"; exit 2 ;;
    esac
    rm -f "$RUN/vvl.log" "$RUN"/hs_err_pid*.log
fi
