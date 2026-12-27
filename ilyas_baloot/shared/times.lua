-- How long every step takes on the table, in milliseconds. The server waits this long, the clients fill it with movement.

Times = { deal = 5100, bid = 950, second = 350, thrown = 1700, contract = 1200, rest = 1900, raise = 1200, open = 250, play = 620, trick = 1050, show = 2900, result = 6200, over = 9000 }

function TimeOf(event)
    local time = Times[event.type] or 0
    if event.type == 'play' then
        time = time + #event.words * 550
    elseif event.type == 'trick' and event.last then
        time = time + 500
    elseif event.type == 'result' and event.kaboot then
        time = time + 4200
    end
    return time
end