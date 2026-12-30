// Compile-only checks for the 64-bit NVTOP ABI used by nvtop.blood.
#include <stddef.h>
#include "nvtop/extract_gpuinfo.h"
#define OFFSET(T, F, N) _Static_assert(offsetof(struct T, F) == N, #T "." #F)
#define GPU(F, N) OFFSET(gpu_info, F, N)
#define PROCESS(F, N) OFFSET(gpu_process, F, N)
_Static_assert(sizeof(struct list_head)==16, "list_head");
_Static_assert(sizeof(struct gpu_info)==768, "gpu_info");
_Static_assert(sizeof(struct gpu_process)==152, "gpu_process");
GPU(list.next,0);
GPU(static_info.device_name,24);
GPU(static_info.max_pcie_gen,280);
GPU(static_info.max_pcie_link_width,284);
GPU(static_info.encode_decode_shared,336);
GPU(dynamic_info.gpu_clock_speed,392);
GPU(dynamic_info.gpu_clock_speed_max,396);
GPU(dynamic_info.mem_clock_speed_max,404);
GPU(dynamic_info.power_draw_max,548);
GPU(dynamic_info.mem_clock_speed,400);
GPU(dynamic_info.gpu_util_rate,408);
GPU(dynamic_info.encoder_rate,432);
GPU(dynamic_info.decoder_rate,436);
GPU(dynamic_info.total_memory,448);
GPU(dynamic_info.used_memory,464);
GPU(dynamic_info.pcie_link_gen,504);
GPU(dynamic_info.pcie_link_width,508);
GPU(dynamic_info.gpu_temp,532);
GPU(dynamic_info.power_draw,544);
GPU(dynamic_info.valid,688);
GPU(processes_count,696);
GPU(processes,704);
GPU(processes_array_size,712);
GPU(pdev,716);
PROCESS(pid,4);
PROCESS(gpu_usage,72);
PROCESS(gpu_memory_usage,88);
PROCESS(valid,144);
