local ffi = ffi or require"ffi"
ffi.cdef[[typedef struct BitFlags{uint32_t bits;}bitflags;]]
local bitflags, istype = ffi.typeof("bitflags"), ffi.istype

local AND, NOT, OR, XOR, SHL, SHR; do
    local bit = bit or require"bit"
    AND = bit.band
    NOT = bit.bnot
    OR = bit.bor
    XOR = bit.bxor
    SHL = bit.lshift
    SHR = bit.rshift
end

local bits = function(value) -- <number>bits or <cdata>bitflags
    return bitflags(value).bits --> number
end

--[[ uint64_t bitflags
    local wsize = 32 -- luaBitOp32
    local mask = 31 -- wsize - 1
    local exp = 5 -- log2(wsize)
    
    setbit = function(self, i)
        local p = ffi.cast("uint32_t *", self)
        local c = SHR(i, exp)
        p[c] = OR(p[c], SHL(1, AND(i, mask)))
        return self
    end
--]]

return ffi.metatype("bitflags", {
    __index = {
        reinit = function(self, ...) -- 0, ..., 31
            local n = 0x0
            for index = 1, select('#', ...) do
                local b = select(index, ...)
                n = OR(n, SHL(1, b))
            end
            self.bits = n
            return self
        end,
        istype = function(self, ctype) -- <string> or <cdata>
            return istype(ctype, self)
        end,
        clone = function(self)
            return bitflags(self)
        end,
        fill = function(self)
            self.bits = -1
            return self
        end,
        clear = function(self)
            self.bits = 0
            return self
        end,
        flip = function(self)
            self.bits = NOT(self.bits)
            return self
        end,
        setbit = function(self, i)
            self.bits = OR(self.bits, SHL(1, i))
            return self
        end,
        getbit = function(self, i)
            return AND(SHR(self.bits, i), 1)
        end,
        unsetbit = function(self, i)
            self.bits = AND(self.bits, NOT(SHL(1, i)))
            return self
        end,
        togglebit = function(self, i)
            self.bits = XOR(self.bits, SHL(1, i))
            return self
        end,
        hasbit = function(self, i)
            return self:getbit(i) ~= 0
        end,
        setflag = function(self, n)
            self.bits = OR(self.bits, bits(n))
            return self
        end,
        getflag = function(self, n)
            return AND(self.bits, bits(n))
        end,
        unsetflag = function(self, n)
            self.bits = AND(self.bits, NOT(bits(n)))
            return self
        end,
        toggleflag = function(self, n)
            self.bits = XOR(self.bits, bits(n))
            return self
        end,
        hasflag = function(self, n)
            local n = bits(n)
            -- return AND(self.bits, n) == n
            return XOR(AND(self.bits, n), n) == 0
        end,
        anyflag = function(self, n)
            return self:getflag(n) ~= 0
        end,
        equal = function(self, n)
            return XOR(self.bits, bits(n)) == 0
        end,
        count = function(self)
            local n, c = self.bits, 0
            while n ~= 0 do
                n = AND(n, n - 1)
                c = c + 1
            end
            return c
        end,
        totable = function(self, dst)
            dst = dst or {}
            local n, offset = self.bits, #dst
            repeat
                table.insert(dst, offset + 1, AND(n, 1))
                n = SHR(n, 1)
            until(n == 0)
            return dst
        end,
        tohex = function(self)
            return string.format("0x%X", self.bits)
        end,
        tobin = function(self)
            --return table.concat(self:totable({"0b"}))
            return table.concat(self:totable({}))
        end,
    },
    __call = function(self, ...)
        return bitflags():reinit(...)
    end
})()

--[[
    local flags = require"bitflags"
    
    local a = flags(0, 2, 4, 6) -- 0b1010101
    local b = flags(1, 2, 3, 4) -- 0b11110
    local c = flags(0, 2, 6)    -- 0b1000101
    local d = flags():setflag(0xAA) -- 0b10101010
    
    tonumber(a:tobin(), 2) == a.bits
    tonumber(b:tohex(), 16) == b.bits
    
    a:istype("bitflags") --> true
    b:istype(c) --> true
    
    a:hasflag(b) --> false
    a:anyflag(b) --> true (2, 4)
    
    a:hasflag(c) --> true
    c:hasflag(a) --> false
    
    local raw = 2^2 + 2^4 + 2^6
    a:hasflag(raw) --> true
--]]
