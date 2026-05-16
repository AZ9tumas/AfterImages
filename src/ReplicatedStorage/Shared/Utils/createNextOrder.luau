local function createNextOrder(maxCounter: number?)
    local counter = 0
    return function(): number
        counter += 1
        if maxCounter and counter >= maxCounter then
            counter = 0
        end
        return counter
    end
end

export type Type = typeof(createNextOrder())

return createNextOrder