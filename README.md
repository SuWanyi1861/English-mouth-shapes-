# ACWR-LipSync · 战团 WSE2 通用口型

提供 40 种姿态、五轴插值和三个独立角色通道。


## 张口与闭口示例

在角色生成后单次执行。第 0 通道在 300 毫秒时达到 AA，600 毫秒时闭口。

    (get_player_agent_no, ":actor"),
    (team_set_slot, 0, slot_team_lip_keys, 0),
    (team_set_slot, 0, slot_team_lip_keys + 1, 300 * acwr_lip_key_scale + 5),
    (team_set_slot, 0, slot_team_lip_keys + 2, 600 * acwr_lip_key_scale),
    (call_script, "script_acwr_lip_start", ":actor", 0, 3),

启动参数依次为 agent ID、通道号 0–2、关键帧总数 2–700。每个通道用同号 team 存储关键帧。第一帧必须为 0，后续毫秒数严格递增，末帧使用 SIL。编码为毫秒数乘 256 再加姿态编号乘 5，编号见 acwr_lip_bank 的注释。五轴依次控制下颌、展唇、圆唇、上唇和舌尖。角色离镜头超过 24 米时停止采样。

## WSE2 着色器

在目标 Shaders/mb.fx 的 matWorld 声明后、毛发和脸部函数前放入 lipsync.hlsl 内容。以下调用限 SHADER_MODEL_3，变量名按目标工程调整。

* 刚性脸部顶点在世界变换前调用 Out.Mouth = AcwrMouth(vPosition,tc); 顶点输出和像素输入共用 float3 Mouth : TEXCOORD5; 或其他空闲语义。tc 为原始 UV。
* 脸部像素着色器得到皮肤颜色后调用 Output.RGBColor.rgb = AcwrLipInterior(Output.RGBColor.rgb,In.Tex0.xy,In.Mouth);
* 共用蒙皮函数时只在 !use_skinning 的脸部路径变形。原 MOD 另一路将 mouth.xy 和 mouth.z 分别传入 Out.Tex0.zw 和 Out.SunLightDir.w，像素端用 float3(In.Tex0.zw,In.SunLightDir.w) 还原。复用前确认分量空闲。
* 胡须在两条毛发顶点路径变换前分别调用 AcwrWhiskers(vPosition); 或 AcwrWhiskers(In.vPosition); 只对正布局生效。
* 在 Shaders 下运行 fxc.exe /D SHADER_MODEL_3 /T fx_2_0 /Fo mb_wse2_3_0.fxo mb.fx 并按目标 WSE2 工程部署。

头部随 hb_head 刚性绘制，matWorld 原点和头骨距离须小于 16 cm。皮肤类型 0、1 分别使用正负布局。自定义头模需校准 AcwrMouth 的 UV 和局部坐标阈值。近景测试两种脸型、胡须和同时发声，检查结束后闭口。

## 开源声明

根据[署名许可证](LICENSE)，你可以免费将本项目用于任何目的，包括商用、修改和闭源集成。唯一条件是分享或分发本项目或含有其内容的作品时，无论是否修改，均须在方便查看的位置注明原作者 **SuWanyi1861（夜幕）**。

## Attribution

You may use this project for any purpose, including commercial use. When sharing or distributing it or a work incorporating it, modified or unmodified, credit **SuWanyi1861（夜幕）** in a reasonably accessible place. See [LICENSE](LICENSE).
