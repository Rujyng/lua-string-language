local ACTIVE_FUNC  = 0
local PASSIVE_FUNC = 1
local PARAM_END    = 2

-- Mark = { index = <int>, kind = <MarkKind> }

stringDefs = {}
stringPos  = {}


function splitNumber(s)
    local i = #s

    while i > 0 and s:sub(i, i):match("%d") do
        i = i - 1
    end

    -- no digits at end
    if i == #s then
        return s, 0
    end

    local numPart = s:sub(i + 1)
    local n = tonumber(numPart) or 0

    -- check sign
    local text = s:sub(1, i)
    if i > 0 then
        local signChar = s:sub(i, i)
        if signChar == "+" or signChar == "-" then
            text = s:sub(1, i - 1)
            if signChar == "-" then
                n = -n
            end
        end
    end

    return text, n
end


local function pushMark(stack, m)
    stack[#stack + 1] = m
end

local function popMark(stack)
    local n = #stack
    if n == 0 then
        return nil, false
    end
    local m = stack[n]
    stack[n] = nil
    return m, true
end

local function clearMarks(stack)
    for i = #stack, 1, -1 do
        stack[i] = nil
    end
end

builtins = {}

builtins["readstring"] = function(params)
    -- params: {"readstring", prompt}
    local prompt = ""
    if #params >= 2 then prompt = params[2] end

    local result = {}

    -- print prompt at beginning
    io.write(prompt); io.flush()

    local b1, b2 = nil, nil

    while true do
        local ch = io.read(1)  -- read one byte
        -- print("ch = ", ch)

        if not ch then
            if b1 ~= nil then result[#result + 1] = string.char(b1) end
            if b2 ~= nil then result[#result + 1] = string.char(b2) end
            return table.concat(result)
        end

        local b = string.byte(ch)

        -- termination character
        -- if ch == "‘" then
        -- UTF-8 encoding for ‘ is 3 bytes: E2 80 98 (never seen this before)
        if b1 == 0xE2 and b2 == 0x80 and b == 0x98 then
            -- discard everything until end-of-line
            while true do
                local ch2 = io.read(1)
                if not ch2 or ch2 == "\n" then
                    break
                end
            end
            return table.concat(result)
        end

        if b1 ~= nil then
            result[#result + 1] = string.char(b1)
            if b1 == 10 then -- '\n'
                io.write(prompt)
                io.flush()
            end
        end

        b1, b2 = b2, b
    end
end

builtins["writestring"] = function(params)
    -- params: {"writestring", value}
    if #params >= 2 then
        print(params[2])
    else
        print()
    end
    return ""
end

builtins["definestring"] = function(params)
    -- params: {"definestring", name, value}
    local name  = ""
    local value = ""

    if #params >= 2 then
        name = params[2]
    end
    if #params >= 3 then
        value = params[3]
    end

    stringDefs[name] = value
    stringPos[name]  = 0

    return ""
end


builtins["removestring"] = function(params)
    -- params: {"removestring", name1, name2, ...}
    for i = 2, #params do
        stringDefs[params[i]] = nil
        stringPos[params[i]]  = nil
    end
    return ""
end

builtins["callstring"] = function(params)
    -- params: {"callstring", name, arg1, arg2, ...}
    local name = ""
    if #params > 1 then
        name = params[2]
    end

    -- lookup
    local stringValue = stringDefs[name]
    if stringValue == nil then
        return ""
    end

    -- collect args
    local args = {}
    if #params > 2 then
        for i = 3, #params do
            args[#args + 1] = params[i]
        end
    end

    local result = {}
    local i = 1

    while i <= #stringValue do
        local ch = stringValue:sub(i, i)

        if ch ~= "$" then
            -- append and move on
            result[#result + 1] = ch
            i = i + 1
        else
            local j = i + 1
            local nextCh = nil
            if j <= #stringValue then
                nextCh = stringValue:sub(j, j)
            end

            if not nextCh or not nextCh:match("%d") then
                -- '$' not followed by a digit
                result[#result + 1] = "$"
                i = i + 1
            else
                -- parse digits after '$' as n
                local n = 0
                while j <= #stringValue do
                    local dj = stringValue:sub(j, j)
                    if not dj:match("%d") then break end
                    n = n * 10 + (string.byte(dj) - string.byte("0"))
                    j = j + 1
                end

                -- replace $n with argn
                if n >= 1 and n <= #args then
                    result[#result + 1] = args[n]
                end

                i = j
            end
        end
    end

    return table.concat(result)
end

builtins["halt"] = function(params)
    os.exit(0)
    return ""
end

builtins["if"] = function(params)
    -- params: {"if", expr, trueStr, falseStr}
    local expr = ""
    local trueStr = ""
    local falseStr = ""

    if #params > 1 then
        expr = params[2]
    end
    if #params > 2 then
        trueStr = params[3]
    end
    if #params > 3 then
        falseStr = params[4]
    end

    if expr == "true" then
        return trueStr
    end

    return falseStr
end

builtins["equal"] = function(params)
    -- params: {"equal", arg1, arg2}
    local arg1 = ""
    local arg2 = ""

    if #params > 1 then
        arg1 = params[2]
    end
    if #params > 2 then
        arg2 = params[3]
    end

    if arg1 == arg2 then
        return "true"
    end

    return ""
end

builtins["add"] = function(params)
    -- params: {"add", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    local prefixA, a = splitNumber(A)
    local _, b = splitNumber(B)

    local r = a + b

    return prefixA .. tostring(r)
end

builtins["subtract"] = function(params)
    -- params: {"subtract", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    local prefixA, a = splitNumber(A)
    local _, b = splitNumber(B)

    local r = a - b

    return prefixA .. tostring(r)
end

builtins["readfile"] = function(params)
    -- params: {"readfile", filename}
    local filename = ""
    if #params > 1 then
        filename = params[2]
    end

    local file = io.open(filename, "rb")
    if not file then
        return "error"
    end

    local data = file:read("*a")
    file:close()

    return data or ""
end

builtins["writefile"] = function(params)
    -- params: {"writefile", filename, value}
    local filename = ""
    local value = ""

    if #params > 1 then
        filename = params[2]
    end
    if #params > 2 then
        value = params[3]
    end

    local file = io.open(filename, "wb")
    if not file then
        return "error"
    end

    file:write(value .. "\n")
    file:close()

    return ""
end

builtins["listnames"] = function(params)
    -- params: {"listnames", sep}
    local sep = ""
    if #params > 1 then
        sep = params[2]
    end

    local names = {}

    for k, _ in pairs(stringDefs) do
        names[#names + 1] = k
    end

    return table.concat(names, sep)
end

builtins["and"] = function(params)
    -- params: {"and", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    if A == "true" and B == "true" then
        return "true"
    end

    return ""
end

builtins["or"] = function(params)
    -- params: {"or", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    if A == "true" or B == "true" then
        return "true"
    end

    return ""
end

builtins["not"] = function(params)
    -- params: {"not", A, B}
    local A = ""

    if #params > 1 then
        A = params[2]
    end

    if A ~= "true" then
        return "true"
    end

    return ""
end

builtins["less"] = function(params)
    -- params: {"less", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    local prefixA, a = splitNumber(A)
    local prefixB, b = splitNumber(B)

    -- special numberic postfix case
    if prefixA ~= A and prefixB ~= B then
        if a < b then
            return "true"
        end
        return ""
    end

    if A < B then
        return "true"
    end
    return ""
end

builtins["greater"] = function(params)
    -- params: {"greater", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    local prefixA, a = splitNumber(A)
    local prefixB, b = splitNumber(B)

    -- special numberic postfix case
    if prefixA ~= A and prefixB ~= B then
        if a > b then
            return "true"
        end
        return ""
    end

    if A > B then
        return "true"
    end
    return ""
end

builtins["beforepattern"] = function(params)
    -- params: {"beforepattern", name, pattern}

    local name = ""
    local pattern = ""

    if #params > 1 then
        name = params[2]
    end
    if #params > 2 then
        pattern = params[3]
    end

    if pattern == "" then
        return ""
    end

    local s = stringDefs[name]
    if s == nil then
        return ""
    end

    local i, _ = string.find(s, pattern)

    if i == nil then
        return ""
    end

    return s:sub(1,i-1)
end

builtins["afterpattern"] = function(params)
    -- params: {"afterpattern", name, pattern}

    local name = ""
    local pattern = ""

    if #params > 1 then
        name = params[2]
    end
    if #params > 2 then
        pattern = params[3]
    end

    if pattern == "" then
        return ""
    end

    local s = stringDefs[name]
    if s == nil then
        return ""
    end

    local _, j = string.find(s, pattern)

    if j == nil then
        return ""
    end

    return s:sub(j+1)
end

builtins["resetstring"] = function(params)
    -- params: {"resetstring", name1, name2, ...}
    for i = 2, #params do
        local name = params[i]
        if stringDefs[name] ~= nil then
            stringPos[name] = 0
        end
    end
    return ""
end

builtins["getcharacter"] = function(params)
    -- params: {"getcharacter", name}
    local name = ""
    if #params > 1 then
        name = params[2]
    end

    local s = stringDefs[name]
    if s == nil then
        return ""
    end

    local pos = stringPos[name] or 0

    if pos >= #s then
        -- null string case
        stringPos[name] = pos + 1
        return ""
    end

    local c = s:sub(pos + 1, pos + 1)
    stringPos[name] = pos + 1
    return c
end

builtins["multiply"] = function(params)
    -- params: {"multiply", A, B}
    local A = ""
    local B = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end

    local prefixA, a = splitNumber(A)
    local _, b = splitNumber(B)

    local r = a * b

    return prefixA .. tostring(r)
end

builtins["divide"] = function(params)
    -- params: {"divide", A, B, Z}
    local A = ""
    local B = ""
    local Z = ""

    if #params > 1 then
        A = params[2]
    end
    if #params > 2 then
        B = params[3]
    end
    if #params > 3 then
        Z = params[4]
    end

    local prefixA, a = splitNumber(A)
    local _, b = splitNumber(B)

    -- divide by zero
    if b == 0 then
        return Z
    end

    -- integer division
    local r = math.floor(a / b)

    return prefixA .. tostring(r)
end


local function main()
    local markStack = {}
    local active  = "(writestring,(readstring,LSL-> ))"
    local passive = ""

    while (true) do
        -- default prompt
        if #active == 0 then
            passive = ""
            active = "(writestring,(readstring,LSL-> ))"
            goto continue
        end

        local c1 = active:sub(1, 1)

        -- \n
        if c1 == "\n" then
            local i = 2
            while i <= #active and active:sub(i, i) == " " do
                i = i + 1
            end
            active = active:sub(i)
            goto continue
        end

        -- start active function
        if c1 == "(" then
            pushMark(markStack, { index = #passive, kind = ACTIVE_FUNC })
            active = active:sub(2)
            goto continue
        end

        -- start passive function
        if #active >= 2 and active:sub(1, 2) == "#(" then
            pushMark(markStack, { index = #passive, kind = PASSIVE_FUNC })
            active = active:sub(3)
            goto continue
        end

        -- ,
        if c1 == "," then
            pushMark(markStack, { index = #passive, kind = PARAM_END })
            active = active:sub(2)
            goto continue
        end

        -- literal string
        if c1 == "<" then
            local closePos = nil
            local rstack = { "<" }
            local ch = ""

            for i = 2, #active do
                ch = active:sub(i, i)

                if ch == "<" then
                    rstack[#rstack + 1] = "<"
                elseif ch == ">" then
                    rstack[#rstack] = nil
                    if #rstack == 0 then
                        closePos = i
                        break
                    end
                end
            end

            if closePos == nil then
                passive = ""
                active = ""
            else
                passive = passive .. active:sub(2, closePos - 1)
                active = active:sub(closePos + 1)
            end

            goto continue
        end

        -- end function
        if active:sub(1, 1) == ")" then
            -- delete ')'
            active = active:sub(2)

            -- get nearest func mark
            local funcMark = nil
            local popped = {}

            while #markStack > 0 do
                local m, ok = popMark(markStack)

                if not ok then 
                    break 
                end

                popped[#popped + 1] = m
                if m.kind == ACTIVE_FUNC or m.kind == PASSIVE_FUNC then
                    funcMark = m
                    break
                end
            end

            if funcMark == nil then
                passive = ""
                active = ""
                clearMarks(markStack)
                goto continue
            end

            local start = funcMark.index
            local finish = #passive

            -- cuts positions
            local cuts = { start }
            
            for _, m in ipairs(popped) do
                if m.kind == PARAM_END and m.index >= start and m.index <= finish then
                    cuts[#cuts + 1] = m.index
                end
            end

            cuts[#cuts + 1] = finish
            table.sort(cuts)

            -- build params
            local rawParams = {}
            for i = 1, #cuts - 1 do
                rawParams[#rawParams + 1] = passive:sub(cuts[i] + 1, cuts[i + 1])
            end

            if #rawParams == 0 or start < 0 or start > #passive then
                passive = ""
                active = ""
                clearMarks(markStack)
                goto continue
            end

            -- passive = passive[:start]
            passive = passive:sub(1, start)

            local funcName = rawParams[1]

            local result
            local fn = builtins[funcName]

            if fn ~= nil then
                result = fn(rawParams)
            else
                local callParams = { "callstring" }
                for i = 1, #rawParams do
                    callParams[#callParams + 1] = rawParams[i]
                end
                result = builtins["callstring"](callParams)
            end

            local forceActive = false
            if funcName == "divide" then
                -- rawParams: {"divide", A, B, Z}
                local B = rawParams[3] or ""
                local _, bNum = splitNumber(B)
                if bNum == 0 then forceActive = true end
            end

            -- active vs passive insertion
            if forceActive or funcMark.kind == ACTIVE_FUNC then
                active = result .. active
            else
                passive = passive .. result
            end

            goto continue
        end

        passive = passive .. active:sub(1, 1)
        active = active:sub(2)


    ::continue::
    end
end

main()
