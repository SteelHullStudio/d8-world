-- Long work in a server script, done in pieces: the game goes on in between, and a script may do only so much at once
-- (Day8 stops it at 2,000,000 instructions without a Wait). local rest = Pause(8) gives a function to call now and then
-- while you work: rest(n), n = about how many thousand instructions that was since the last call (10 when left out). It
-- waits when `slice` milliseconds have gone by, and also when the count comes to 400: a fast server does millions of
-- instructions in those milliseconds, and has to stop in time too. slice: a number, or a function that gives one and is
-- asked at every pause.

function Pause(slice)
    local clock, done = GetGameTimer, 0
    local since, long = clock(), 0
    return function(n)
        done = done + (n or 10)
        if done < 400 and clock() - since < long then return end
        Wait(0)
        long = type(slice) == 'function' and slice() or slice
        since, done = clock(), 0
    end
end
