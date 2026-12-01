addon.name      = 'meteorologist';
addon.author    = 'Matix and Hugin';
addon.version   = '4.0.1';
addon.desc      = 'Provides weather information in chat.';
addon.link      = 'https://github.com/clanofartisans/meteorologist';

require('common');
local chat = require('chat');

local weather_table = T{
    [0] = 'Clear',
    [1] = 'Sunshine',
    [2] = 'Clouds',
    [3] = 'Fog',
    [4] = 'Fire',
    [5] = 'Fire x2',
    [6] = 'Water',
    [7] = 'Water x2',
    [8] = 'Earth',
    [9] = 'Earth x2',
    [10] = 'Wind',
    [11] = 'Wind x2',
    [12] = 'Ice',
    [13] = 'Ice x2',
    [14] = 'Thunder',
    [15] = 'Thunder x2',
    [16] = 'Light',
    [17] = 'Light x2',
    [18] = 'Dark',
    [19] = 'Dark x2'
};

--[[
* Reads the current weather id from client memory.
*
* Only correct once the zone has finished loading: the client applies a new zone's weather
* during zone setup, well after the zone-in packet arrives. Use it for /weather and on load,
* never on zone-in.
--]]
local function read_weather()
    local match = ashita.memory.find('FFXiMain.dll', 0, '66A1????????663D????72', 0, 0);
    if (match == 0) then
        return nil;
    end

    local pointer = ashita.memory.read_uint32(match + 0x02);
    if (pointer == 0) then
        return nil;
    end

    return ashita.memory.read_uint8(pointer);
end

--[[
* Prints the given weather id to chat.
--]]
local function print_weather(id)
    local name = weather_table[id];
    if (name == nil) then
        name = ('Unknown (%s)'):fmt(tostring(id));
    end

    print(chat.header(addon.name):append(chat.message('Current Weather - ')):append(chat.color1(6, name)));
end

--[[
* event: command
* desc : Event called when the addon is processing a command.
--]]
ashita.events.register('command', 'command_cb', function (e)
    -- Parse the command arguments..
    local args = e.command:args();
    if (#args == 0 or (args[1] ~= '/weather')) then
        return;
    end

    -- Block all meteorologist related commands..
    e.blocked = true;

    print_weather(read_weather());
end);

--[[
* event: load
* desc : Event called when the addon is being loaded.
--]]
ashita.events.register('load', 'load_cb', function ()
    ashita.tasks.once(1, function ()
        print_weather(read_weather());
    end);
end);

--[[
* event: packet_in
* desc : Event called when the addon is processing incoming packets.
--]]
ashita.events.register('packet_in', 'packet_in_cb', function (e)
    -- Packet: Zone Enter (GP_SERV_LOGIN) - WeatherNumber is a uint16 at 0x68.
    -- Read it from the packet: memory still holds no weather until the zone has loaded.
    if (e.id == 0x000A) then
        local id = struct.unpack('H', e.data_modified, 0x68 + 0x01);
        ashita.tasks.once(1, function ()
            print_weather(id);
        end);
        return;
    end

    -- Packet: Weather Change (GP_SERV_WEATHER) - WeatherNumber is a uint16 at 0x08.
    if (e.id == 0x0057) then
        print_weather(struct.unpack('H', e.data_modified, 0x08 + 0x01));
        return;
    end
end);
