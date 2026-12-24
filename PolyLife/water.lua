local Water = {}

local water_size = 280
local grid_subdivision = 120
local water_mesh = nil

local box_colliders = {}
local player_collider = nil

local function create_uniform_grid(size, subs)
  local step = size / (subs - 1)
  local half = size / 2
  local pts = {}

  for z = 1, subs do
    pts[z] = {}
    for x = 1, subs do
      pts[z][x] = {-half + (x - 1) * step, -half + (z - 1) * step}
    end
  end

  return pts
end

local function generate_water_vertices(size, subdivisions)
  local vertices = {}
  local pts = create_uniform_grid(size, subdivisions)

  for z = 1, subdivisions - 1 do
    for x = 1, subdivisions - 1 do
      local p00 = pts[z][x]
      local p01 = pts[z+1][x]
      local p10 = pts[z][x+1]
      local p11 = pts[z+1][x+1]

      table.insert(vertices, {p00[1], 0, p00[2]})
      table.insert(vertices, {p01[1], 0, p01[2]})
      table.insert(vertices, {p10[1], 0, p10[2]})
      table.insert(vertices, {p10[1], 0, p10[2]})
      table.insert(vertices, {p01[1], 0, p01[2]})
      table.insert(vertices, {p11[1], 0, p11[2]})
    end
  end
  return vertices
end

local function raw_water_height(x, z, time)
  return math.sin(x * 0.5 + time) * 0.4 +
         math.cos(z * 0.4 + time * 0.8) * 0.4 +
         math.sin((x - z) * 1.2 + time * 1.5) * 0.15
end

local function get_triangle_height(x, z, size, subs, height_fn, time)
  local half = size / 2
  local step = size / (subs - 1)
  local lx = math.max(0, math.min((x + half) / step, subs - 1))
  local lz = math.max(0, math.min((z + half) / step, subs - 1))
  local x0, z0 = math.floor(lx), math.floor(lz)

  if x0 >= subs - 1 then
    x0 = subs - 2
  end
  if z0 >= subs -1 then
    z0 = subs - 2
  end

  local u, v = lx - x0, lz - z0
  local px0, pz0 = -half + x0 * step, -half + z0 * step
  local px1, pz1 = -half + (x0 + 1) * step, -half + (z0 + 1) * step
  local h00 = height_fn(px0, pz0, time)
  local h10 = height_fn(px1, pz0, time)
  local h01 = height_fn(px0, pz1, time)
  local h11 = height_fn(px1, pz1, time)

  if u + v <= 1.0 then
    return h00 + (h10 - h00) * u + (h01 - h00) * v
  else
    return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)
  end
end

function Water.getHeight(x, z, time)
  return get_triangle_height(x, z, water_size, grid_subdivision, raw_water_height, time)
end

function Water.load()
  master_shader = lovr.graphics.newShader([[
    out vec3 worldPos;
    out vec4 vertColor;
    uniform float time;
    uniform float is_water;

    vec4 lovrmain() {
      vec3 pos = VertexPosition.xyz;

      if (is_water > 0.5) {
        float wave = sin(pos.x * 0.5 + time) * 0.4;
        wave += cos(pos.z * 0.4 + time * 0.8) * 0.4;
        wave += sin((pos.x - pos.z) * 1.2 + time * 1.5) * 0.15;
        pos.y += wave;
      }
      
      worldPos = (Transform * vec4(pos, 1.0)).xyz;
      vertColor = VertexColor;

      return Projection * View * vec4(worldPos, 1.0);
    }
  ]], [[
    in vec3 worldPos;
    in vec4 vertColor;
    uniform float fogDensity;
    uniform vec3 cameraPos;
    uniform float is_water;

    vec4 lovrmain() {
      vec3 dx = dFdx(worldPos);
      vec3 dy = dFdy(worldPos);
      vec3 faceNormal = normalize(cross(dx, dy));

      if (is_water < 0.5) {
        vec3 lightX = mix(vec3(0.18, 0.22, 0.30), vec3(0.35, 0.30, 0.25), faceNormal.x * 0.5 + 0.5);
        vec3 lightY = mix(vec3(0.12, 0.12, 0.18), vec3(0.45, 0.50, 0.55), faceNormal.y * 0.5 + 0.5);
        vec3 lightZ = mix(vec3(0.15, 0.20, 0.28), vec3(0.32, 0.35, 0.28), faceNormal.z * 0.5 + 0.5);

        vec3 sunDir = normalize(vec3(0.8, 0.7, 0.4));
        float sunDot = dot(faceNormal, sunDir);
        float sunWrapped = pow(sunDot * 0.5 + 0.5, 2.0);

        vec3 sunLight = vec3(0.9, 0.85, 0.7) * sunWrapped * 0.5;
        vec3 totalLight = lightX * 0.30 + lightY * 0.30 + lightZ * 0.30 + sunLight;
        totalLight = clamp(totalLight, 0.0, 1.0);
        vec4 baseColor = vec4((Color.rgb * vertColor.rgb) * totalLight, Color.a * vertColor.a);

        if (fogDensity > 0.0) {
          float dist = distance(worldPos, cameraPos);
          float fogAmount = clamp(1.0 - exp(-dist * fogDensity), 0.0, 1.0);
          vec3 fogColor = vec3(0.02, 0.12, 0.25);
          return vec4(mix(baseColor.rgb, fogColor, fogAmount), baseColor.a);
        }
        
        return baseColor;
      }
      vec3 sunDir = normalize(vec3(0.6, 0.7, 0.4));
      float sunDiff = max(dot(faceNormal, sunDir), 0.0);

      vec3 fillDir = normalize(vec3(-0.6, -0.5, -0.6));
      float fillDiff = max(dot(faceNormal, fillDir), 0.0);
      float skyDiff = max(faceNormal.y, 0.0);
      float facetLight = (sunDiff * 0.55) + (fillDiff * 0.35) + (skyDiff * 0.25) + 0.15;

      vec3 waterBase = vec3(0.05, 0.45, 0.65) * facetLight;
      vec3 viewDir = normalize(cameraPos - worldPos);
      vec3 reflectDir = reflect(-sunDir, faceNormal);

      float spec = pow(max(dot(viewDir, reflectDir), 0.0), 32.0);
      vec3 sunSpecular = vec3(0.8, 0.95, 1.0) * spec * 1.0;
      float fresnel = pow(1.0 - max(dot(viewDir, faceNormal), 0.0), 2.5);

      vec3 skyReflect = vec3(0.3, 0.6, 0.85) * fresnel * 0.4;
      vec4 finalWater = vec4(waterBase + sunSpecular + skyReflect, 0.55);

      if (fogDensity > 0.0) {
        float dist = distance(worldPos, cameraPos);
        float fogAmount = clamp(1.0 - exp(-dist * fogDensity), 0.0, 1.0);
        vec3 fogColor = vec3(0.02, 0.12, 0.25);
        return vec4(mix(finalWater.rgb, fogColor, fogAmount), finalWater.a);
      }
      
      return finalWater;
    }
  ]])

  local vertex_format = {
    { 'VertexPosition', 'vec3' },
    { 'VertexColor', 'vec4' }
  }

  local raw_water_vertices = generate_water_vertices(water_size, grid_subdivision)
  local formatted_water_vertices = {}

  for i = 1, #raw_water_vertices do
    local v = raw_water_vertices[i]
    table.insert(formatted_water_vertices, {v[1], v[2], v[3], 1.0, 1.0, 1.0, 1.0})
  end

  water_mesh = lovr.graphics.newMesh(vertex_format, formatted_water_vertices)
end

function Water.update(dt, current_time)
  local fluid_density = 5.0
  local gravity = 9.81
  local box_size = 1.0
  local half_bounds = water_size / 2

  for _, collider in ipairs(box_colliders) do
    local x, y, z = collider:getPosition()
    local bottom = y - 0.5

    if math.abs(x) <= half_bounds and math.abs(z) <= half_bounds then
      local local_water_level = Water.getHeight(x, z, current_time)

      if bottom < local_water_level then
        local submerged = math.min(1.0, (local_water_level - bottom) / box_size)
        local bouyant_force = submerged * (box_size^3) * fluid_density * gravity
        collider:applyForce(0, bouyant_force, 0)

        local vx, vy, vz = collider:getLinearVelocity()
        local drag = 2.0 * submerged
        collider:applyForce(-vx * drag, -vy * drag, -vz * drag)

        local ax, ay, az = collider:getAngularVelocity()
        collider:applyTorque(-ax * drag, -ay * drag, -az * drag)
      end
    end
  end

  if player_collider then
    local px, py, pz = player_collider:getPosition()
    local p_bottom = py - 0.9

    if math.abs(px) <= half_bounds and math.abs(pz) <= half_bounds then
        local water_lvl = Water.getHeight(px, pz, current_time)

        if p_bottom < water_lvl then
            local submerged = math.min(1.0, (water_lvl - p_bottom) / 1.8)
            local bouyant_force = submerged * 75.0 * 1.2 * gravity
            player_collider:applyForce(0, bouyant_force, 0)

            if lovr.system.isKeyDown('space') then
                player_collider:applyForce(0, 450.0, 0)
            end

            local vx, vy, vz = player_collider:getLinearVelocity()
            local drag = 3.5 * submerged
            player_collider:applyForce(-vx * drag, -vy * drag, -vz * drag)
        end
    end
  end
end

function Water.draw(pass)
  pass:send('is_water', 1.0)
  pass:setColor(1, 1, 1, 0.55)
  pass:draw(water_mesh)
end

return Water