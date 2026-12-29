#if defined(SHADER_MODEL_3)
// MS supplies the world origin of hb_head in metres. All of the face and
// Rigid head attachments share three independent animation channels.
// w is zero on release, otherwise its sign selects the original face UV layout.
// Its magnitude carries the tongue position. Pose is in centimetres.
float4 vAcwrAnchor0 = float4(0,0,0,0);
float4 vAcwrAnchor1 = float4(0,0,0,0);
float4 vAcwrAnchor2 = float4(0,0,0,0);
float4 vAcwrPose0 = float4(0,0,0,0);
float4 vAcwrPose1 = float4(0,0,0,0);
float4 vAcwrPose2 = float4(0,0,0,0);
float AcwrAnchorRange(float3 root, float4 anchor)
{
    float3 d = root - anchor.xyz;
    return abs(anchor.w) < 0.5f ? 1000.0f : dot(d,d);
}

float4 AcwrAnchor(out float4 pose)
{
    pose = 0;
    float4 owner = 0;
    [branch] if (abs(vAcwrAnchor0.w) + abs(vAcwrAnchor1.w) + abs(vAcwrAnchor2.w) > 0.5f)
    {
        float3 root = mul(matWorld, float4(0,0,0,1)).xyz;
        float p = AcwrAnchorRange(root, vAcwrAnchor0);
        float u = AcwrAnchorRange(root, vAcwrAnchor1);
        float s = AcwrAnchorRange(root, vAcwrAnchor2);
        float nearest = min(p,min(u,s));
        // Small tolerance for milliseconds of movement between a tick and a draw.
        [branch] if (nearest < 0.0256f)
        {
            owner = p <= nearest ? vAcwrAnchor0 : (u <= s ? vAcwrAnchor1 : vAcwrAnchor2);
            pose = (p <= nearest ? vAcwrPose0 : (u <= s ? vAcwrPose1 : vAcwrPose2)) * 0.01f;
        }
    }
    return owner;
}

// Deform the generated mesh in place. Its UV lip loops stay put during face
// generation even when a player edits mouth width, chin, age or face depth.
// Both halves of the original head must have the same blend at the centre.
float3 AcwrMouth(inout float4 p, float2 tex)
{
    float4 q;
    float anchor = AcwrAnchor(q).w;
    [branch] if (abs(anchor) < 0.5f) return 0;
    float ax = abs(p.x);
    float v = min(tex.y,1.0f-tex.y);
    float u = abs(tex.x-0.5f);
    float front = smoothstep(0.016f,0.081f,p.z) * (1-smoothstep(0.055f,0.081f,ax));
    float lower = anchor > 0 ? saturate((0.272f-v)/0.014f) : saturate((0.316f-v)/0.007f);
    float lip = front * (1-smoothstep(0.051f,0.088f,u)) * (1-smoothstep(0.052f,0.073f,p.y))
        * smoothstep(0.018f,0.038f,p.y);
    float jaw = front * smoothstep(-0.05f,0.013f,p.y) * (1-smoothstep(0.050f,0.069f,p.y));
    float taper = 1-smoothstep(0.014f,0.049f,ax);
    float weight = lower * jaw * lerp(0.84f, taper, lip);
    float bite = (1-smoothstep(0.003f,0.006f,q.x))*smoothstep(0.002f,0.003f,q.w);
    float delta = weight*q.x;
    p.y += lip*((1-lower)*q.w + lower*bite*0.0025f) - delta;
    p.x += clamp(p.x*55.0f,-1,1)*q.y*lip;
    p.z += lip*(q.z-lower*bite*0.002f) - 0.18f*delta;
    // Interpolating the same jaw weight keeps teeth level on both UV layouts.
    return float3(sign(anchor) * q.x * 1000.0f * front * (1-smoothstep(0.070f,0.095f,p.y)), abs(anchor)-1.0f, 1-lower);
}

// Same bone origin as the face. Only forward hairs near the mouth and chin
// move. Sideburns, scalp and the hair behind the ears keep their original pose.
void AcwrWhiskers(inout float4 p)
{
    float4 q;
    float anchor = AcwrAnchor(q).w;
    [branch] if (anchor < 0.5f) return;
    float ax = abs(p.x);
    float front = smoothstep(0.038f,0.083f,p.z) * (1-smoothstep(0.034f,0.063f,ax));
    float lip = front * (1-smoothstep(0.049f,0.075f,p.y));
    float corner = smoothstep(0.010f,0.026f,ax);
    float beard = 1-smoothstep(0.038f-0.012f*corner,0.043f-0.003f*corner,p.y);
    float jaw = q.x * beard * lip * (1-smoothstep(0.021f,0.062f,ax));
    // Moustache roots follow the upper lip. Leave the natural overlap of
    // the tips intact, including the long drooping styles.
    float upper = (1-beard) * lip;
    p.y += q.w*upper*0.72f - jaw*0.94f;
    p.z += q.z*lip*(0.78f-0.58f*beard) - jaw*0.15f;
    p.x += q.y*lip*clamp(p.x*48.0f,-1,1)*(0.50f-0.32f*beard);
}

// Shade the strip of original triangles between the two lip loops. No extra
// mesh, sampler, alpha cutout, or change to the player's face textures.
float3 AcwrLipInterior(float3 skin, float2 tc, float3 mouth)
{
    [branch] if (abs(mouth.x)<0.3f) return skin;
    float u = abs(tc.x-0.5f);
    float h = saturate(mouth.z);
    float radius = u * (mouth.x>0 ? 18.9f : 21.5f);
    float curve = radius*radius;
    float edge = min(h,1-h) - 0.24f*curve*curve;
    float cover = smoothstep(0.0f,0.08f,edge)*(1-smoothstep(0.81f,1.0f,radius))*saturate(abs(mouth.x)*0.30f);
    float teeth = smoothstep(0.71f,0.77f,h) * (1-smoothstep(0.88f,1.0f,h))
        * (1-smoothstep(0.49f,0.88f,radius)) * (0.64f+0.36f*smoothstep(0.0f,0.034f,radius));
    float tip = 0.20f + 0.62f*mouth.y - 0.67f*curve;
    float3 shade = lerp(float3(0.094f,0.032f,0.030f),float3(0.48f,0.20f,0.18f),1-smoothstep(tip-0.1f,tip+0.01f,h));
    shade = lerp(shade,float3(0.85f,0.79f,0.69f),teeth);
    return lerp(skin,shade*saturate(0.14f+dot(skin,float3(0.93f,0.74f,0.45f))),cover);
}
#endif
