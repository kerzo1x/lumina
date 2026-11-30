package dev.lumina.render;

import net.vulkanmod.vulkan.Vulkan;
import net.vulkanmod.vulkan.memory.MemoryManager;
import net.vulkanmod.vulkan.texture.VulkanImage;

import static org.lwjgl.vulkan.VK10.*;

/**
 * A depth-only view of a depth/stencil image, for sampling it in a shader.
 *
 * VulkanMod's own view of the main depth image (VK_FORMAT_D24_UNORM_S8_UINT and the like) covers both the depth and
 * the stencil aspect. That view is fine as an attachment, but a sampled image view may name only one of the two
 * (VUID-VkDescriptorImageInfo-imageView-01976). The Windows Intel driver let it pass; Mesa's driver reads the
 * descriptor wrongly and crashes in vkUpdateDescriptorSets, in whatever draw next updates that descriptor set
 * (the hand, an entity, another mod's pass), which is why the crash showed up in places that had nothing to do
 * with the depth buffer.
 *
 * The returned wrapper shares the image (and its sampler) with the source, never owns it: it must not be freed
 * through VulkanMod. Its layout field is set from the source before every use, so VulkanMod writes the right
 * layout into the descriptor and does not try to transition the image on its own.
 */
final class DepthView {
    private VulkanImage source;
    private VulkanImage view;

    /** The depth-only view of {@code depth}, created again when the image behind it changes (resize). */
    VulkanImage of(VulkanImage depth) {
        if (!VulkanImage.isDepthFormat(depth.format) || (depth.aspect & VK_IMAGE_ASPECT_STENCIL_BIT) == 0)
            return depth;

        if (this.source != depth || this.view == null || this.view.getId() != depth.getId()) {
            release();
            long imageView = VulkanImage.createImageView(depth.getId(), VK_IMAGE_VIEW_TYPE_2D, depth.format,
                                                         VK_IMAGE_ASPECT_DEPTH_BIT, 1, 0, 1);
            this.view = new VulkanImage("Lumina depth-only view", depth.getId(), depth.format, 1, depth.width,
                                        depth.height, depth.formatSize, depth.usage, imageView);
            this.source = depth;
        }

        this.view.setSampler(depth.getSampler());
        this.view.setCurrentLayout(depth.getCurrentLayout());
        return this.view;
    }

    /** Destroys the view once the frames that may still use it are done. */
    void release() {
        if (this.view == null)
            return;
        long imageView = this.view.getImageView();
        MemoryManager.getInstance().addFrameOp(() -> vkDestroyImageView(Vulkan.getVkDevice(), imageView, null));
        this.view = null;
        this.source = null;
    }
}
