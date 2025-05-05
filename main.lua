local bit = require("bit")
local band, bor, bnot, rshift, lshift = bit.band, bit.bor, bit.bnot, bit.rshift, bit.lshift

local PLAYER_X = false
local PLAYER_O = true

local game = {
    player = PLAYER_X,
    x = 0,
    o = 0,
    bestMove = -1
}

local cellSize = math.min(love.graphics.getWidth(), love.graphics.getHeight()) * 0.2
local gridOffsetX = (love.graphics.getWidth() - 3 * cellSize) / 2
local gridOffsetY = cellSize

local font

local winMasks = {
    0x007, -- 000000111
    0x038, -- 000111000
    0x1C0, -- 111000000
    0x049, -- 001001001
    0x092, -- 010010010
    0x124, -- 100100100
    0x111, -- 100010001
    0x054  -- 001010100
}

local function checkMask(value, mask)
    return band(value, mask) == mask
end

local function checkBit(value, pos)
    return band(rshift(value, pos), 1) == 1
end

local function setBit(value, pos)
    return bor(value, lshift(1, pos))
end

local function checkWin(state)
    for _, mask in ipairs(winMasks) do
        if checkMask(state, mask) then
            return true
        end
    end
    return false
end

local function isDraw()
	 return band(bor(game.x, game.o), 0x1FF) == 0x1FF
end

local function gameOver()
    return checkWin(game.x) or checkWin(game.o) or isDraw()
end

local function minimax(side, vice, isMax, alpha, beta)
    local SCORE_D = 0
    local SCORE_W = 100
    local SCORE_L = -SCORE_W

    if checkWin(side) then
        return SCORE_W
    end
    if checkWin(vice) then
        return SCORE_L
    end
    if band(bor(side, vice), 0x1FF) == 0x1FF then
        return SCORE_D
    end

    for i = 0, 8 do
        if not checkBit(bor(side, vice), i) then
            if isMax then
                local value = minimax(setBit(side, i), vice, not isMax, alpha, beta)
                alpha = math.max(alpha, value)
            else
                local value = minimax(side, setBit(vice, i), not isMax, alpha, beta)
                beta = math.min(beta, value)
            end
            if beta <= alpha then
                break
            end
        end
    end

    return isMax and alpha or beta
end

local function findBestMove()
    local bestMove = -1
    local bestVal = -0x777
    local alpha = -0x777
    local beta =  0x777
    local scores = {}

    for i = 0, 8 do
			 if not checkBit(bor(game.x, game.o), i) then
            local moveVal
            if game.player == PLAYER_X then
                moveVal = minimax(setBit(game.x, i), game.o, false, alpha, beta)
            else
                moveVal = minimax(setBit(game.o, i), game.x, false, alpha, beta)
            end
            scores[i] = moveVal
            if moveVal > bestVal then
                bestMove = i
                bestVal = moveVal
            end
        end
    end
    return bestMove, scores
end

local function resetGame()
    local best, scores = findBestMove()
    game = {
        player = PLAYER_X,
        x = 0,
        o = 0,
        bestMove = -1,
        scoreMap = nil
    }
		game.bestMove, game.scoreMap = findBestMove()
end

function love.load()
    font = love.graphics.newFont(32)
    love.graphics.setFont(font)
		-- love.window.setMode(800, 600, {fullscreen = true})
		resetGame()
    -- game.bestMove = findBestMove()
end

function love.draw()
    -- Draw grid
    for i = 1, 2 do
        love.graphics.line(gridOffsetX + i * cellSize, gridOffsetY, gridOffsetX + i * cellSize, gridOffsetY + 3 * cellSize)
        love.graphics.line(gridOffsetX, gridOffsetY + i * cellSize, gridOffsetX + 3 * cellSize, gridOffsetY + i * cellSize)
    end

    -- Draw marks and AI score
    for i = 0, 8 do
        local x = i % 3
        local y = math.floor(i / 3)
        local cellX = gridOffsetX + x * cellSize
        local cellY = gridOffsetY + y * cellSize
        local centerX = cellX + cellSize / 2
        local centerY = cellY + cellSize / 2

        if checkBit(game.x, i) then
            love.graphics.print("X", centerX - 10, centerY - 16)
        elseif checkBit(game.o, i) then
            love.graphics.print("O", centerX - 10, centerY - 16)
        else
            -- Show AI evaluation score
            if game.scoreMap and game.scoreMap[i] then
                local score = game.scoreMap[i]
                if score > 0 then
                    love.graphics.setColor(0.2, 0.8, 0.2) -- green
                elseif score < 0 then
                    love.graphics.setColor(0.9, 0.3, 0.3) -- red
                else
                    love.graphics.setColor(0.7, 0.7, 0.7) -- gray
                end
                love.graphics.print(tostring(score), cellX + 5, cellY + 5)
                love.graphics.setColor(1, 1, 1)
            end
        end
    end

    -- Draw suggested move
    if not gameOver() and game.bestMove >= 0 then
        local x = game.bestMove % 3
        local y = math.floor(game.bestMove / 3)
        love.graphics.setColor(1, 0, 0)
        love.graphics.setLineStyle("rough")
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", gridOffsetX + x * cellSize, gridOffsetY + y * cellSize, cellSize, cellSize)
        love.graphics.setColor(1, 1, 1)
    end

    -- Draw game over message
    if gameOver() then
        local message
        if checkWin(game.x) then
            message = "Player X wins!"
        elseif checkWin(game.o) then
            message = "Player O wins!"
        else
            message = "It's a draw!"
        end
        love.graphics.print(message, gridOffsetX, gridOffsetY + 3 * cellSize + 20)
    end
end


function love.draw_unused()
    -- Draw grid
    for i = 1, 2 do
        love.graphics.line(gridOffsetX + i * cellSize, gridOffsetY, gridOffsetX + i * cellSize, gridOffsetY + 3 * cellSize)
        love.graphics.line(gridOffsetX, gridOffsetY + i * cellSize, gridOffsetX + 3 * cellSize, gridOffsetY + i * cellSize)
    end

    -- Draw marks
    for i = 0, 8 do
        local x = i % 3
        local y = math.floor(i / 3)
        local centerX = gridOffsetX + x * cellSize + cellSize / 2
        local centerY = gridOffsetY + y * cellSize + cellSize / 2

        if checkBit(game.x, i) then
            love.graphics.print("X", centerX - 10, centerY - 16)
        elseif checkBit(game.o, i) then
            love.graphics.print("O", centerX - 10, centerY - 16)
        end
    end

    -- Draw suggested move
    if not gameOver() and game.bestMove >= 0 then
        local x = game.bestMove % 3
        local y = math.floor(game.bestMove / 3)
        local centerX = gridOffsetX + x * cellSize + cellSize / 2
        local centerY = gridOffsetY + y * cellSize + cellSize / 2

        love.graphics.setColor(1, 0, 0)
        love.graphics.setLineStyle("rough")
        love.graphics.setLineWidth(2)
        -- love.graphics.setLineStipple(4, 4)
        love.graphics.rectangle("line", gridOffsetX + x * cellSize, gridOffsetY + y * cellSize, cellSize, cellSize)
        love.graphics.setColor(1, 1, 1)
    end

    -- Draw game over message
    if gameOver() then
        local message
        if checkWin(game.x) then
            message = "Player X wins!"
        elseif checkWin(game.o) then
            message = "Player O wins!"
        else
            message = "It's a draw!"
        end
        love.graphics.print(message, gridOffsetX, gridOffsetY + 3 * cellSize + 20)
    end
end

function love.mousepressed(x, y, button)
    if gameOver() then
        return
    end

    if button == 1 then
        local gridX = math.floor((x - gridOffsetX) / cellSize)
        local gridY = math.floor((y - gridOffsetY) / cellSize)
        if gridX >= 0 and gridX < 3 and gridY >= 0 and gridY < 3 then
            local pos = gridY * 3 + gridX
            if not checkBit(bor(game.x, game.o), pos) then
                if game.player == PLAYER_X then
                    game.x = setBit(game.x, pos)
                else
                    game.o = setBit(game.o, pos)
                end
                game.player = not game.player
								game.bestMove, game.scoreMap = findBestMove()
            end
        end
    end
end

function love.keypressed(key)
    if key == "r" then
        resetGame()
    end
end
