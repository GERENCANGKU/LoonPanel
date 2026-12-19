import SwiftUI
import UIKit

enum BrandIcons {
    private static var cache: [String: UIImage] = [:]

    static func image(for key: String) -> UIImage? {
        if let cached = cache[key] { return cached }
        guard let b64 = data[key], let raw = Data(base64Encoded: b64),
              let img = UIImage(data: raw) else { return nil }
        cache[key] = img
        return img
    }

    private static let data: [String: String] = [
        "chatgpt": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAGhElEQVR4nLVXXUhUWxT+9oyKojnMSOWDaUoYg0w/GpQPPjhRROSD" +
            "MZo/+VMPvRYIBaFFYxgEoagEYyY9JChEYGJamfYQoaEyVpjVg2lGOpOiodmMc853H+LsOye1ud3LXXAeztl77fXt71t77XUESeIP" +
            "jCQ0FyEEhBB/4r7Gwv7pRFVVAQAGg0EXNPj7/wZAVVUZYGFhAR6PB0ajERaLBWazGQCgKApIQgghGTIajaEZYggLBAIkycHBQRYW" +
            "FtJgMBCAfPLy8jg0NBTSfyMTv8sBbee3bt3CmTNnAABHjhxBWloaSOLVq1fo7e1FREQEnE4nfvz4gU+fPsFkMiE9PR3Hjh2DyWTS" +
            "MfiPGdCQd3R0EAD379/PN2/erJl3+fJlHSPBT3x8PO/evftbJtYFoCgKV1dX6fP5uG3bNiYnJ3NxcVE3Z2hoiDk5OQRAi8VCp9NJ" +
            "t9vNyclJvn37lnV1dUxISCAAXr16Va4bEkDwpMePHxMAm5ub5bfZ2VlWVFTIXZaWlvLdu3fr7u7z58/MyMggAHZ2dq7LhA6AFnx+" +
            "fp41NTVMTExkZGQkP378SFVV2dXVxaSkJAKg3W7n8+fPpe/3799ZW1vLxsZGXZDx8XGGh4czIyODgUCAqqquD0AbGBsbY1pamtxh" +
            "TEwMPR4PSTI3N5cA2NLSolvk/v37tNls0mffvn3s7e2V4/n5+QTAiYmJNSxDC66qKr1eL3fs2EEAvH37NktKSgiAc3NzciEhhHQe" +
            "Hh6WoIQQrKysZFVVlQRSUFDA6elpulwuCiHY19e3RgYEfzh37hwBsL6+niRZXl5OAJyfnydJOhwOGgwGTk5O8vz58zKQxWLhwMCA" +
            "XNTtdvP48eMEQJPJxIMHD1IIwf7+fqqqqgegUb+wsMCYmBjabDYqisJAIMDS0lIdAI2BrVu3EgCzs7N59OhRAmBycjKbmpro9/vl" +
            "4g8fPuTu3bsJgOHh4RwdHV0rgfYyMDCgOzIkWVZWRgD0er0kyaKiIgLgzp072d7eLue1trZK6Q4cOMAnT57IMb/fz+vXrxMAMzMz" +
            "ubS0JCUnSWh09PT00GAwsKGhQQ6Wl5dTCEG/309FUehwOHQ5EbyQx+NhbGyslOXEiRO6wnXjxg0CYHV1tS4PJAPDw8MEwKqqKumk" +
            "7bitrY0kWVxcTABcWVlhIBCgoihS0+XlZUZERDA7O5unTp0iAEZHR7OtrU3Os1qtNJvNXFpakhuQObC0tESz2Uyr1UpVVakoCu/d" +
            "u0ez2SwLjt1uZ0REBJeXl9cAWFlZIQAWFxeTJLu7uyUTmmknZHh4WOaC7hRcunSJAFhXVyedxsfH5XEEwNjYWM7Ozq6RYG5ujgDo" +
            "cDioKAp9Ph+FECwpKZFzGxsbaTAY2NPTI2XQ1YHFxUVmZmYSAGtra7m6uiqBPH36VI6lpKSwtbVVjrW3t9NqtRIAi4qKSJJer5cA" +
            "ePLkSTnP6XQSAF++fKlnQHshydHRUYaFhREA9+7dK9GS5OrqKpuampiSkkIAPHz4MA8dOkQA3LJlC4UQzM/PJ/mznGuSaHLZbDZG" +
            "R0dzYWHh7xzQFtfqdH9/P4UQzMrKYlRUlKQ1OKNHRka4efNmKcuFCxc4NTVFg8FAh8OhA6BJUF9fTwA8e/asjEdSD4Ak+/r6KISg" +
            "y+Xi1NQUCwoKZKDq6mrW1NQwMjJSdkNut1sCE0LIpNNyorCwkC6XiwCYmppKr9errwO/SjAxMUEAPH36tFz42bNnUn9Nmu7ubgZb" +
            "S0sLATA3N1fmwKZNm6SPzWaT13bwjai7jrUjtWfPHprNZs7MzOjGmpubefPmTV1yvnjxgna7nQCYlJTEzs5OqqrK6elpRkVFMTEx" +
            "kdeuXZO6/9qU6ABoMjx48IAAmJWVxS9fvnA9e//+vbwrALCiokIeT5Jsbm4mAN21/Ecd0ZUrVwiACQkJbGho4NjYGKempjg4OMjK" +
            "ykrGxcURAHNycmRh0ezr169MSkri9u3b6ff7ZSlfzzbsCcmfusbHx2/YdAaXbc1ev37N9PR0AuCjR49I/r4137At11rpxcVFdHV1" +
            "we1249u3b0hNTQUAXLx4ET6fD3a7Hbt27UJYWBg+fPiAjo4OAMCdO3dQVlYGRVFgNBrXC/HTNoQWAvnIyIhstYKfvLw8joyMhPQP" +
            "yUAQQCiKAgDyt0sIIXc1Pz+PmZkZhIeHw2KxIC4uTsdgKAsJYCPb6Kf0T39W/zUAzfgff9f/ApRBgNZpW29QAAAAAElFTkSuQmCC",
        "openai": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAFvUlEQVR4nM2XW0iU3xrGn2/UdLDRYWKmtKYDSpSnTuCFTElQEUli" +
            "EySBRQeKiLIoKCnpSsS68UK66HAl1U3ohUiGHRRJEisiooawBIs8gcfSQZv5fvti7xmcdMr2f0P7ufpgrfW+v/V+63vX8xkA+ouy" +
            "/M3k/xcAsX8yGZBpmgJkGIYAWSwWWSz//T6M+Z6BUNK5FIIKhfoTqHlVYGby+vp6NTU1aWxsTE6nU8XFxdqyZcucUIZhRIUO6bcV" +
            "CCXv6+tTYWGhPnz4oLy8PLlcLr17907d3d06dOiQCgoK5PP5ZLPZ5PF4lJ6ePgs+WoKoMk2TQCDAxMQEa9asIT8/ny9fvkTMOX78" +
            "OJJITEzE7XaTlJREXFwc+/btY2RkJBwnmn4JMD09DUBFRQVLly6NGGttbWXdunW4XC4qKyvp7+8HYHx8nEePHrFq1SrWr1/PxMQE" +
            "pmlGhZgTYObkt2/fkpqaSk1NDQA9PT3s378fwzDwer10dXWF5w4PD4efBwcHsdvtXLp0CYBAIDA/ANM0CQaDBAIBSktLiYmJQRIt" +
            "LS2YpklRURFut5tnz56F1zQ1NbF69WokceXKFb59+wZAdXU1DoeDqampWRuLChAMBgE4cuQIDoeD5uZm3G43Dx48ACA3N5fy8nIA" +
            "Pn78yMGDB7Hb7Rw4cICamhpSUlJYsWIFdXV1dHV1kZiYyKdPnyJiRwUIlenp06dI4s2bNwA4HA4ePnwIgMfj4dSpU9y8eZOFCxci" +
            "icLCwnCMsbExzp8/T2xsLDk5OTidTgYHB6OegwiAHz9+AFBSUsK2bdsAGBoawul0hitQVFSExWIhLS2Nu3fvUl9fT2ZmJhkZGdy7" +
            "dy8cy+fzsXv3biTR2to6vwqEJuzYsYMzZ84QDAYZGhoiJSWF1tZWgsEg+fn57Nq1K/xeASYnJ/F6vUgiLy+P58+fh8fOnTvHokWL" +
            "GB0dBWafA8tPPUGSlJCQoNHRUVksFsXExGhwcFAvXryQxWKRYRjKzMzUggUL5Pf75ff7ZbValZGRoezsbKWlpWnz5s0qKytTIBBQ" +
            "VVWVJOn27duSpGAwGNGH5gTIz89XQ0ODpqamZLPZdOHCBZWVlWnv3r0aGBiQ1Wqd1dCmp6flcDhUW1ur69ev6+rVqxoZGVFcXJwK" +
            "CgrU1tb279b7U1eMAIiJiZEkHTt2TPHx8Tp79qwsFosqKyvV0dGhkZER+Xw+vXr1SuPj47JarbJarZqcnNTr169lGIZM01R2draS" +
            "kpIUCARkmqbsdrump6fnBIj6GXZ2diKJ7du3h78GgPr6enJycsjIyKCuro47d+6wcuVKJFFUVATAkydPSExMpK+vD4CtW7dy+PBh" +
            "YHZDmrMRmaZJf38/LpeLjRs3YrFYKC0tjeh0e/bsQRLJycncunWL06dP4/F4AGhpaSEhIQGAjo4OJNHe3j4/gFAFurq6sNlsfP78" +
            "mcbGRtLT01myZAnV1dUUFxdjt9s5evQo3d3dAFy+fJnc3FwAHj9+jMvl4v79+yQlJVFaWhoR+7cVAPD7/TgcjvAdMDU1RVVVFfHx" +
            "8WzYsIGWlpbwmubmZpYtW4bX68U0Tdra2jAMA8MwuHjxYjj5vFrxzDKVl5djt9sZGBgIj33//j387PP5KCwsRBInTpygt7cXgJqa" +
            "GpYvX8779+8jNjWXot6GwWCQyclJNm3ahNvtprGxMdxMent7qaioYPHixeTl5dHR0RGxPjU1lWvXroUr9ytF9QMh6vHxcUpKSoiN" +
            "jcVms4VNhyROnjwZsebr1694PB5ycnLw+/0EAoFf7h7gl5aMGXaqp6dHnZ2dGh4eVlZWlhoaGnTjxg253W5lZWVpdHRU7e3tWrt2" +
            "rRobG+V0On9vxzRPT8h/7PfPevnypWprazUwMKDk5GTt3LlTXq93Fvw/AghppvUOwUSz3vNN/kcA0aBC9juUNHRhzVf/COB/ob/+" +
            "b/jXAf4Fa2sAwI1k/m8AAAAASUVORK5CYII=",
        "claude": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAIFElEQVR4nMWXe4wdZRnGf983c+bMuezZPbvdbXe3N3uDGm0rilII" +
            "KA1CG1FSCRdNqiRKFRVNATEmGDVK4h/cDYmxYIzloola8FKbGN2gkBAKsRGKdC20tt1u2+3u9uye25yZ73v9Y2bOOYVo0H+YZJIz" +
            "lzPv+z3P877v86mDd14vvIOHfieDv/0ElErO//C60vHz/+Nw305wCVsggoigvexbntugjnIyKNcF+d8Y/e8IKIWEId7gMMPbbmfg" +
            "8q1IGHRWqxSELYpr3kempw8Jw3OfvQ1UNGLB2jhzsckZr0KJgAnpu3gLpXUfon/TNfiLVyJBExwXadbJLVvD6Pa7KG/aCiZMvqqR" +
            "KEKiEAXJ9ySJY+N3khgaAVRyw1qQ5LdScRBjCE4eJarXEBF6L9wErQZKKSRo4I++C+U4EAZgIpR2kHqVTLFEpncgpkcpsF3UiI0T" +
            "AjSKODBxUGVNzGt9Htus4eSLzL84Rnh6AoDC2gvwhhYjrQZoF5XNAYpwagIRwdYq+CPLWfLlu1l887fILlyCtII4CaRLIwpMhFbW" +
            "ohDQTgy51iCW0vpL8IcWY+pVbKPG7NhuFAqn0EPvRVdim3VUxsPtWwAIUXUeWg288kIWfeYOVDaL01sm078Ia7q0IYIS2lTEIhRQ" +
            "yUu21cRfvIqFN97KyM130fuBD4O1VPc/S+PwQZTjUvrgJryBRWBCMuUhJAhoHjuE9gss2nYbbqkPpTWN1w9Qe+0lnGweEj2oRGdK" +
            "BIWg25BIKl5NNHua1tQETr7I0HW3MLh1O9Zapv+wCzEWt7ef8ke2xiseHCaamyGaPMLCG7+Kv3Q1WIuZr3DqiYc64tY6DYEondxP" +
            "q6B9gsp4RGdPc2Ln96ge2AdA32VbWLrjHkxlhtlnngKlKF1wKf7ytTi5PPXxl+nbdC29F1+Jrc+jPJ9Tv/wR0dwM2vNjWlOtO26s" +
            "s0SMui0IrUEMWItys5h6lcmf3cPMnscx1Tnyq9ex9I4HiOo1wpkpnFKZ0sWbsa2A7PASBjZ/Cmk2cEplpvc8Ru3AC+h8ERvUsdUK" +
            "Zv4sYiJUFAI2zgZQ4zuuEbSTiCJtHIJy4iZpanP4oysZvHY7+fM2gDHYRg2V8TCNGjqTQfsFpNVEeT61A/s4et8O3FIZ5WXRhV78" +
            "0RU4xRK1g/uJKjMo7XTijO+4RtooiI3bLoIYg5gItIs0ayCW8hXXseDjN+EWikgUtaGNyxhwM8yOPUVYOUPh3ReSXTiKzveg/Two" +
            "zYlHvk91/7PoXLHd8DoJmBCd72Xw2i+gPA9TmcW2GkhQhyjEBk1apybIjK5gYNMn0TkfjH1Lu1V+Ps6pPk84O0UweYzm0dcIjozT" +
            "nDgMNoqHlwgocLEm0YCLbVQJjh/CW7wSt38I7WXRuSLadXF6SiBgZqdirQjnBlcKGzSpvvQMjUN/p/7GP7CVM9igiQ2aoBROT1/X" +
            "RI2rQI1/7WrpNAmwzToojUqVqxXKyWCDGohQ2riZoetuQWe8ePhonTQSB1OtYBpVlJcFK5hmHduoIWFA4/VXqTy3BzFhu+RBcGM4" +
            "kjLUbsyXVjGvWiNhiK3P4S87n/KVN1C68HKaR/+JUyiRKS9AgiYiFu15tKZPMr3352SHRvBXvZfsyHIyA0M4uQLFdRsx8zNUntuD" +
            "LpQS3SjctP7jSjAxNyZGxNbmcQcW0b/18/Rd+jFUJsvM3icRpem7ZAvNY4fwR1egrMG2muTXrAcRjt9/B3bv47j9i9A9fRTO24Bt" +
            "BdReeQHtF8AkOsCixr+yOQbEScyE1mAtEtQpbLiMBZ+4iezIcuqHXuHUrntwewdYctu9TO99EuV6+EtXY8OA4vkXUNk3Rm7FWnQm" +
            "y7EHv05r4jA6l8fWq6AUOpsDx+mUu0jSiJxMZ1Zbg23W6b3ieka/+B10vsDU7kc4fu8ObLPOyPZv03jjVaaf/gmF8zfQOnmUqV//" +
            "GBu1yC1bw+lfPEw4e5qld/4Qf9kabKOK07cAXeqPUU5LNqFddzTQmddKO4RnJpkZ283EQ99k5nc/BaUY/txdKNfh1GP3gVa45UFs" +
            "o0rj1X3MPf9HvOGl9F6ymeMPfoPqgRcYufUH5Favx9bmIGwlOnM6sZROHZGhPasFlOdR3/9XTj/xAK3JIyjHZeDqz5Jfs47JXffR" +
            "GP8buVXrUNkcZm4alfWZ2fsEzX8dpLh+Iz3vv4wT99/O2Wd+w+ANt6Kzflz/0ImVVEGXJ0w8XOKMlJfDLZZAaYoXXUX/lk8z/fvH" +
            "qL44hvbzuKUyKEU0X0FnfKLpSaZ278QGTQau3oa/8j1MP72TyUfvTjjv6hnSMSZdCUhXhsmdMASE0sarqPzlt0w//Sjaz4HSZIaX" +
            "I1GIqVbilRTL1F9+nrNjTyHGItrByRWJzpxAovAtHTOl3e3wEc+CNgrJxFJKcXLnd2MH5GXBWrTj4i9ZhdKaaL6CUhoJW+h8kZk9" +
            "uzj7519hGzXQGpVJbLwJOyh07THctmNNwUhdq3LaoEij1jXBwJqIuX1/Ijx7hvDUsXg/kPZ4peOyc724r0StDr2pzrTb8R/jX/qo" +
            "tFFIg9hkXqduViccpm5ZBDERYiJ0xku8hNCuqJRnxwFjOqvWTkxx1yLdDuxdq8eCpM3CgiRdMpWKUijHRTk6vk7aKmKSpA3nlHfq" +
            "N4zpUJz4Dd3+gI5tcpyQjq9TZNISamsl3WhI1w6oazSn/zM25axrMV1J2tSSiSSzXccrMabTsdKdy5uRevMux3TtqtIkzxE1CYqq" +
            "k5Q1/BtdCiW5rRt21AAAAABJRU5ErkJggg==",
        "anthropic": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEqUlEQVR4nO2Xz2sUdxjGn/n1nd2d3WlSM2t044LgJacKBg0eRCsU" +
            "USxNBEFoA97qqdp6rRX/BFuPRaMGjckmNvagknpIt0mkttGgRILRjSmC0JoNu5mZnd3vPD0kWE3WREXqJS/M5Z3hnc+8z/vleUcJ" +
            "Ao94j6G+z5evAKwAAID+Jg+TRBiGAABFUaCq6pL5dwpAEkKYeLFp5bIPgBBCANCe54PAg6Io7w6AJHTdwMOHDzE5OQlFUWFZMWzc" +
            "+BFU1UAuN4lHj3IAgGTSQWNjIyqV8utBBIHH17mkrHDXrk8YiUSYSCRo2zbHxu6RJG/eHGIsFqVlWdywYQNnZp5RyjJLJXfZusuK" +
            "JaWEYZi4det3ZLODqKurQ13dKniej97eywCApqYmbN++HUIITE1NIZPpgarqkFIu24BlAUgCUHD+fAdKpQAA4LoebDuBS5e6UCzO" +
            "QFV1tLa2wHU9RKNRZDK9CEMJTdOWLr4cAEmYponp6b9x7dp1JBJxGIYBx6mDpmkYHx/HwMCvAIC9ez/FunUpCCEwNDSEu3dHIUTk" +
            "+el4KwApJVTVQF/fz3j8+DF8v4SdOz/G0aPfIJ/PQ9M0dHR0gAyRTK7Gnj17MDs7C9/30dnZBUBZFmDJISyVXFYqZe7evZs1NTWM" +
            "RCLs6emm6xbY0JCi4zisr6/n+Ph9hmHI4eFB1tR8wGQyycbGRk5P/0MpA5ZKbzGEYRhCiAhu3/4Tg4O/QQgD6XQaW7duhRBR7Nix" +
            "A67rolAooLf3MhRFwaZNTdi8eTOCoIxcLoerV69CVQ1IWXlzCeZap6CzswtBUEahUERb2xdYvXoNNE3D4cNfQQgBIQS6u7vheUXo" +
            "uoF9+1rh+x5M08SFC50gQ2jaq5WueofE/PA9w5UrV2BZFqLRKHzfx7lzZ3H27BncuTMKx3FgmibGxu5jYCALEmhp+Qyp1NwwZrNZ" +
            "jI3dW3oYq+niugWSZEfHORqGYDq9jg0NDaytrWU8Hmc8HmcikWAqlWI6nWYkEmFb2+ckJUny0KEvGYvFGIvFePz4dyRJ1y28/gxo" +
            "moYwlLh48RJMU0DKENPT0yiXy1AUdd5sFOTzeXieh9raWly/3o9c7hFI4sCBA9B1HZZlIZPpQaEwM+8Xi2ORF4RhCNOMYnT0DrLZ" +
            "LCzLghAC7e1nYFkWwlBCURRIGcIwDJw8+T2Gh4fheR56e3/CkSNfo7l5C5qamjAyMoKJiQn09/+ClpZWBEERur7gla9q/7Fj39K2" +
            "bdq2zYMHD/JVkcl0MRaL0XEcbtu2jUHgkyRPnfqB0WiUq1Z9yP3795MkS6XZRRJg4bmXssynT59w7do1NAyDqqryxo1+VioVFosz" +
            "9LwiPa9I1y2yVPKYzz/j+vXraRgGAbCv7zJJ8smTKdbX11PXdeq6zpGRP0iG9P2XIaracblcxokTJ6DrBgxDR3PzFgBykY4kYds2" +
            "Tp/+EQ8eTIAkHMeBlBUkk0m0t5/B1NRfc1rrOsJwsTkpi/8L5rxfUf5jm1s8qsfcohJd8AEeSCzIc77OyztCFYC5oi9a6aLBWRBS" +
            "ynnXBFRVfb6SvZjXNK3qglIV4P+M974VrwCsAPwLt1loLdNYnpsAAAAASUVORK5CYII=",
        "grok": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAGv0lEQVR4nKVXTWhUyRb+6lbVvd0J6U4m0egihERlFEMSiKhBAgpC" +
            "kIDSEMWFD6Kb6EvPQ8Q/BBWXKmbhi4+3MHmzfCCiCC5UdBHFhdsEM+LPCD2i5MdMJ+l0m763vll035vupNt5PweK213Uqe+cU+d8" +
            "p0pgWUR+mJqamuj8/PxhANuFEFsANACoAuAA0AAkSotHMgMgK4RYAJAgOQHgVVVV1b9nZ2eTACwAphC08Eut9VFjzDnLsn4sA/I/" +
            "Cck3UsqrS0tL/yJpASAA+l4LIYRRSv0dQDyvY/KLRMH4j/EKvszvbxlj4LruEMm/CSEEACrkQuIppYYADABw83PW/+FwUWSFEDDG" +
            "GJKmuro6blmWEELESUoLgKe17isAl38GblkWlFJQSkFKGfzOObXCEiFAEsYYq7e3VzqO4wohBhzH+QsAD9FotFpr/avW2mitPa01" +
            "yw3HcWjbth/WkiMUCtG27SIdADx//jz37NlDAJ7jOEYp9SEajVYLpVS/EOKfyJ15Wc+llMhkMgCAzZs3Y+/evWhoaMDatWvx+fNn" +
            "jI+P49mzZ/jy5QsAwLZtSCmRTqdx5coV1NbWIh6PIxQKwfM8A8AieRxKqZ/z3rvf8xwAd+zYwQcPHnBhYYGlZGpqisPDw2xpaQki" +
            "NTAwwFQqxbq6OlqWRcdxmMcySqmfobV+mQcqGf7CEGaz2SLAdDrNubk5Li0tBXMfP35kb28vAfDIkSMkycHBQQJgOBzmCqyX0Fr/" +
            "lv9jyoFfunSJJOl5Hkny6dOnPH78ODs6Otjc3Myuri6eOXOGR48eDTyPxWLMZrM0xjAWi1EIUWiAj5WA1nq2lOehUIgAuG/fvgA8" +
            "mUzy8OHD301CAOzu7ubi4iI9z2Mmk2FLSwsB+OEvHL9Da71QygClFG3b5ps3b2iM4eLiop/FDIVCDIfDdByHjuMwFAoxEokQADs7" +
            "O5lKpUiS2WyW375949atW8sZkEap5AuHwwTAgwcPBmfrn2NFRcUqY/3127ZtYyqVouu6wZcku7u7A8NX6LoWSjQWY3K94tChQyCJ" +
            "6elp3LhxA0opeJ5XtFYphXQ6jba2NoyOjiKRSKC9vR0nT56ElLmtGxoaAlJaWd1Y6Y1t25RSMhwOc2JigiR5//59AigimELP29ra" +
            "OD8/z3v37nHdunUEwPr6es7MzJAkb968WS4CLEk8xhhorRGJRAAA4+PjEEIEHvnElE6n0draisePH2NwcBCxWAyTk5OwbRvJZBKT" +
            "k5MAgMbGxqLIFkWwlAEAQBJkrql9/foVJIMQ+qzY1taGkZERHDt2DA8fPkQoFAJJuK4Ly7IC5iwF/F0DChoIgOUzJBls3N7ejng8" +
            "jr6+PoyNjSEcDsN13UBXSona2loAwPT0NIBcE1uZQ6uOwFdOp9N4+/YtAGD37t2QUsLzPGSzWTQ0NGDXrl04depUEbgfHZLYvn07" +
            "1q9fDwB4/fp1YMAqKVWGFRUVBMCzZ8+SJF3X5f79+4ncjYl1dXXUWlMIsSqxfN2RkZGAC3bu3Fm2DKG1TpeiYCEEt2zZEjBaIpHg" +
            "xo0bKaWkbdvBKNSprKwkAPb09AQc8Pz5c0opSzY5pdQCtNa/lypFn7snJydJkolEgh0dHVRKBZRbqOPPdXV1cWZmhq7r0vM8dnZ2" +
            "li1BrfUstNaJlc3IcRxalsUNGzaQJN+9e8dNmzYFIK2trWxsbKSUkkII2rbNpqYmXr16lZlMJvD+4sWL5SjYx/qtZDv2Ceb27duc" +
            "mJhgY2MjAfDAgQO8c+cOU6kUp6am+OLFCz569IivXr1iMpksatXXr18PwFcSmI8lpXy56kLig/f09HB0dJRr1qwJNrp27VrJi0ih" +
            "fPjwIbgPlAEvvpAopfp9q/z+397ezqGhIdbX1xddJACwubmZ586d45MnT/j+/Xt++vSJY2NjvHv3Lk+cOMG6urpyYV8VAaVUPyKR" +
            "yA9a618dxzFCCK+pqYmnT58OMroweXwDAVAIwcrKSkYikSBq/nzBxaMcuH8prYEQAo7j9EkpWVVVlY3FYqaysrJkjftG+ABSSlqW" +
            "FZRmOBwuF/LC5Mvmf/cBuYeDFEJ4AG5FIpG/Li4uuq7rWrZtW9/jcJ+yCxn0T8QAMCSVEOIfrusOMP8wMSQtY8xPc3Nzt0gqrbVl" +
            "cugelp9oq8RvWGXAmdf197BIKpK3Lly48BNz70Oz/EjMeRMXQhwzxvyCXJ/wX0n/zbvQF1G4hzHml/ze/tvTz5tluXz5sgUA0Wi0" +
            "RinVr5QazvNEIs+Y6VK9Y0V5pfNrE1rrl0qpYaVUfzQarSnE8OUPj7/yANqTlF0AAAAASUVORK5CYII=",
        "perplexity": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAGu0lEQVR4nMWXW2xT9xnAf+cWwLU1ypoRIExNREgbJJYX2AxOV6mT" +
            "mqZL1xJVWMoTJFzFhFRQR1hlNEFb+gAPdExUaF0fE0YfQEIGDV7qBHUSOFwqRcXgTFpJpDgxXnw7yfE53x4cH8V17E6Tpn3SkY7+" +
            "3/X//b8rwAvAX4CsoigC/E+/BR3ZBZ0vAHyxgHSWIq5llK7rout6TWVV+Eu6vlCAPFAHKAtfBaiqiuM4S6Gqwg/wlAyZZykLS2cv" +
            "vdQq69atXbitVoYDpL+/T/r7+yr4NK1I29i4TlpbWyv4vkdf6bqSgL6+XRKLPZK2tpfd88WC4vEnEo8/KRNY4m1re1lisUeye/eu" +
            "Mpnf/9RabpydzbBhQwvDwyN0dr6ObduoqoqiFF9qenqa6elpABRFQVVVbNums/N1hodH2LChhXQ6U/upaiF1XcdxHLLZDOHwdQYG" +
            "jmHbNiKCqqrouo6u66iqiohg2zYDA8cIh6+TzWZwHAdd12saUBMr4qCqKnv27GXbtm189NHHtLS0sHt3H45TxAFusH3++Z/ZtWs3" +
            "J0+e5Pbt24TDYURqB2+FB1RVxTAMDMNAVTUANE0jFAoRDO6kt7eX+/fv09zcRD5vks+bNDc38eDBA3p7ewkGdxIKhdA0bUGetkhe" +
            "pcMrThzHwTRNLMsimUwiIqRSKQCGhi7R0NDA5OQk4XCYNWtWs2ZNA+FwmO+++ycNDQ0MDV0CIJVKISIkk0ksy8I0zSXTUqEYjW7e" +
            "vvJKB6+99is0TWPz5s10d3dz+fJficWeUFdnkE6nWbFiBQcP7sfn+xEAmcws58//iXzexOfzYVkWGze2sGNHD1evXuHhw2+wbZtb" +
            "t27y1VeRihohgBiGIYCcOnVSRERSqWeSSCQkHn8iMzPTkk7PSjo9K7lcTiYmnkomkxIRSxzHkkzmXzI5OSG5XFYymbSk07MyMzMt" +
            "8fgTSSSmJJV6JiIip06dLNMFSEUQ5vN5LGue9et/imnm0XUDy7KK7lIULMti7949nD//R+bm5hGB5ctXEAr9gbNnzy5kh4bjCIZh" +
            "UChYLF++gpmZafL5fMUTVBigacUgtG0byypgWYUy/CefnOb993/HiRMn6OrqQlHg2rVrnDlzhk2b2jh06Lfk83kURaFQKPIaho1h" +
            "GGja0llf5pZQ6AMRccTn84miKO651/ucXLo0JCIi+/fvE0BGR6MSjUYFkP3794mISDR6V9ra2lyZiqKIz+cTEUdCoQ8qnqBqIRIR" +
            "ACzLoqnpRYaHR3jnnR288UYnFy585hYfRSkWpQsXPqOzs5O2tk0MD0d4661uLMty5VSDqgaUFPj9P+frr/9OY+M6/P5fcP36DbdC" +
            "Fg3FrXg3btwgEAgwNzfPlStX+fDDU+i6XtOIKgYozM/PsWXLFm7evMWzZ0n8/m3cuXN3IbAKKIpS9hUKBQzD4M6dO7z66i95+PAB" +
            "x4//njff7MI0Tap0+qUNEBFMc47Vq3+Cx/McR48eJRaLucpL3ikUChQKBbc3lIz49ttHHDt2DMdxmJubc2mWgoosKL6rQn9/P+3t" +
            "mxERdN1wi0ep43k8Hlat+jEAHo+HXC6HpmkuTak7dnf/msbG9SiKsqQRFQZYVvFWFy9epDg5FV3sOA51dXXMz8+zdu1avvzyMs3N" +
            "zQDcuvU3enreZWJiwqVRlKJzDx48BEChUJnS7qVZNLHU19dLe/vPpKmpSfbs6RcRkbff/o07ULS2bpTHj2NimqZMTj6VycmnYpp5" +
            "efw4Jq2tG93ho6urS0REDhw4IE1NL0p7e7vU19dXTEduDJTck0gkuHfvPuPj40xNTQGgaTq2bbN161YikQgrVz6P3+8nHh8nHh/H" +
            "79/GypXPE4lE2Lp1C7Zto+vFbjg1NcX4+D+4d+8eiUSiTBcsEYSKorit0zAMAJLJJIHAdkZGhslmc3R0dDA6OorX68Xr9TI6OkpH" +
            "RwfZbI6RkRECgQDJ5DOAMlmlSWoxVBggIjiOg+M4LkNf3y4ikWGi0SiBwHbGxsbcYCyNaWNjYwQC24lGo0QiEfbt27twIVx51TKh" +
            "6lDa09Mjtm2LiMjg4KB4PJ4yfDR6V6LRu2VnHo9HBgcHRUTEtm0JBnf+90Opqqqoqsqnn54jGAy6qWbbNoDrgdK/pmnkcjmCwSDn" +
            "zp0rG2CrQc2ZUFHg9OmPGRg47la8xYPEqlWryuhLNUBEOHz4MKaZd0ezGkqqr17Lli2rWLEW0x858p4cOfJexWKymN7r9dZcTH5w" +
            "NatWwf4TqMHrrmYqMESNrlhLuaZpNV1cKutVoKT7/7ue/xuXbFFsEXAyJwAAAABJRU5ErkJggg==",
        "poe": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAGJklEQVR4nK2XXWwcVxXHf/fOzM7G9jau7aQ0iohtxapWwa1pauzy" +
            "UAig0spVWy8NStvQhI9EgSfUBEcChIqQqoQIeKAPQUJCyApSSCM+6qAAfiito6C0dWqbJIqpSOwMjglRPvyBOp6de3iYmWVn13Hq" +
            "0COdvbs7d87/3P85955zIS1W2fcuYD/wDjADGECWoTPxu/uB7ltgpMSOxxagH7ixTMDbOXMIaK3AKomOx8cAr+zFIhD+H8BhbCP5" +
            "7cUY5ZglSh4F5uKJCyyf8qXUxDYlxni0HFvF1EyXrfrDAq7UxPY0UahVwsKhspWnXtJai23bYlnWB1bbtkVrfSsnEoz+BLwLmI3j" +
            "9WHSvlQ4QqLE7LSBLwB18Z+lxNBaIyJ0dXWxZ88eXNdFRFCqxNqiopRidnaWAwcOcPr0aQBEJDUldiIHbAYYLvMqRTsgAwMDcidy" +
            "5MgRAcR1XVFKLbY7DDCsYipy5StIPM7lcly8eJFcLkcYhmitU88rVy4ihGGI4zhMTEzQ0dHB3Nxcld0ymU3oUOWT1qxZQz6fZ/fu" +
            "3XieR39/f4lKYwyWZaWMaa0JggDbtktgO3fuxLZtDh48yPnz57l8+TIKhZByQpIP0VqLUko2bNggZ8+eFRGRwcHBqiSqqalZNLnq" +
            "6uqq/jt16pSIiIyOjUpzS7MopUSr9O6oSrrOzk7y+TwiwsmTJ9Fa4zgODQ0NDAwMMDk5SaFQQGtNNptFa82OHTvwPI+jR49SW1uL" +
            "67oADA8PIyK0f6ydT2zsjljTSR7GuJVBCYIAYwwA2WwWYwxBENDe3k5PTw+NjY1s2bIFYwxhGGKMYevWraxcuZJCoUBbWxu+76OU" +
            "IpPJRIH2b1IT5tjctAtb2QnzizuQxLByuyVxFxEsyyrlRDKKCL7v4zhO6plSCq00oQR87iO91NWuTtmtciAxEIYhQRCUMt/zPDzP" +
            "QynF2NhYySmAkZERlFJMTU0xMTGBZVlorSkWixSLRQTByWSYn/sXax9+jrtaHoqd09VlcWpqCqUUlmXR1NSEMQatNePj4/T09LB+" +
            "/XqOHTsGgO/7APT19XHixAlGRka4cuUKWmuMMTQ2NGLbNk7R4ZLncb8KqKlfS23DOmYuvA0qWn8pI5VSYlmW9Pb2yr59++TcuXNS" +
            "KBTEcRzJZDKlebZti+M4pdGyrNIz13XFcRzZvn27nBk7I3u/1ycf//SDkr9ro/zmoUF5sHe/3NvxVISnbVGpjKiQ7u5ujh8/zvT0" +
            "NL7vo3XkcZKklTmSJKbruqxqWsUjn30EGc/w1L1P89UHvsHo5Fvsved1Fq5c5NLwqyhtpxlINKlqgAwNDd3RUfzan34v9+m8zG8W" +
            "eWPTW7J33Tel1fmoPLzriKzbuLnEQFUOJAkIYNt26Xi1tMX169e5MX+TW9UjEUEBvr/AKz//KYXm5xn85x8pjL5Ay6e2sn7LYepX" +
            "r2Ps6LfjFwzJplzUpIgQBAGWZXFiaIiv7dqJXdRkbJdFygECWNriP/Pz+F6RH296ju//7bt0b3uFltX38/aff8Jfx19n7t9/j+0b" +
            "sYlapFy1uciBhoYGrl29xjMvfJEnZzex/4GXmJzzEGMQFILCoAGFUTr6XatY07aWyevjvCuXuC/bzK9f7mLBvxkZVhrEAMzZwHtA" +
            "R7yA1LlgjOH0O8O8+J09NE+t4mdP/IIfnfkBv7r6B+pXtlKUEFCIiotMHBsDmKvChZlxNjzWR3DNY8G/ibYyiCkiYpIC+J4Cfgh8" +
            "i6hGp3p2jcZgaMs2M/KZk/zOe5Vt/3iZrzz7JrO+x/vF90FbiAaj+N9ogRGD69aQcR3+8ts+pi+8GVXDaOUJ1gGATqKeoKolSyrX" +
            "4/dsksMbfyk5XStf3zYqX3p6QGrcRlnh3i0rMvWSdetlhRuN5eq69QJVzUjS/MwStYNA1CAu2pSWG3j2icPy4pfPiWPXlQ6u6vlp" +
            "VUqJSpfgBONQAq6IWuQl23JbZ+Xzn3xJVt2djw1bsXNLqFJSwUB5W94aY9/JxeT2K1+E9lteTKJ8i2TJq5lSViWdt9MPdDVLJDkV" +
            "W+P4zCxzlUvpDaI8a6nAqpLybdhN+nq+XMrLr+ddZXZTW/2/NP4zx4AS8a4AAAAASUVORK5CYII=",
        "gemini": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAGXklEQVR4nNVXS4xcRxU9t6re636v59fz6Zn2P8Ri4cEJxFEEeDEe" +
            "5MAiEl5Aj8CIxdiGbAAlOLHkoKjdkhcgAZFslIWxkE0cFt0CIbFKBJq2kJMgy7FNwJKRg4aEscfz6enp6c/7VNVlMR7bMbE9PYqE" +
            "OMt6r+4995x6t94F/h/BgAAAvXv3Xv3l3XvvXmsXai2bCLAAoAk/ZiYA+M3KWrtomzXn84IBCp955jMQIqsTfrayZ892Bojz+bbj" +
            "tb2hXC4LAtjE8b6Em1AylVY1b3A/AVxeQzxq5+WVChvnz2cA8Xfter1LXh/mvUxl0tu0fc8v9t/AkSNEhcKq7WiPcbksqFCwGnjR" +
            "9zt7626HrrudmrvX9TqSniOitlVYtQKcy0kqlczsN776pBclz9VUh6r4A1TxM5jz1/FMamP8b9PxhaNHP3uxmGM5ViLziRHIA+II" +
            "8pgcmXR7+pp/4UTPY9cTvabiD8oZfwhziQFTTW2UU5R6tze4thMoRwUAWIUVD5WL8xDDuRwRCrZrc+OMk04/9mGy3yz4GTnjD2I2" +
            "kcGc2yenOKkDf+iJS/6TrxcKBZsbHibk+aHxH6gAF3OSxkoGAOYP5H7leqnxD2RaL1BW3aT1uOGvw4LTjVnVh6r0UaWk5mSHqof2" +
            "xMQh+SwA5IosS2P3t+NjCTCDykdG5GjhrL709MHU+u3/OO366a9NRd26orJq1s1gClswqwYwJ9JcEx7VyEMLCjELQ54j64Etmub0" +
            "+IXC+mauyLKUgwUR35cAA4Q8qAyI0QI0AMwd3fGUinpepY6eHZOmS8/SI6oiM5jlDbgpBzFv+rBgerghXGrAQcQSmgkaQksPSkf2" +
            "ArT4/vmX6G0AGMmzOgtYFMDAMhkCln2mwp1WOvPapqxqdj3PgfNDTnTKf+kBUxVZeR2PYoY2oGIyWIizqNpOrutOasJFxAIRE8yt" +
            "moxlI1whObZsgZ8rJX56/hBN3y49zwIFsrcVyAPixd9vftyGGGdD3/S8ZP9c3cU0Z2zN6RLTZiOu662Y1p9CxQ5iKepDzXTaeuwL" +
            "aBeaCTEEAIYFAQwwwxJBiCTAgZ0D44xJilOXDuI9gOxtBep/Gvp20hcvRTXe6iWEqocCDePoGeqRNdtNU9EGfMjrMWU3YDHYjKUo" +
            "i1bYh6Woi4M4RTASbJflXzGV77jNzLAkIaUD6Mhq6Yj3bYyjFw/TmY/chiYlYH2JZstFyygKWKFqHVRdi5oJoRsWFakRixgtoWGE" +
            "JSEMrBW4nY+XyyK6iwSB8V/H755DmAfEc+e2Pq5hx6tuaq/T5fVNLbmYjVLmuu6T00EG75ssKs0swtY6hMEgEPaC407Y2IXVDjQE" +
            "cCfpvRbMw+I17ejTlw+5f12xQKwcwgJg0zuvXRzY+c8fOM14+2KAn2lHWdGbkDqBOPI0HNVC0qlDqQaEqgMyAIkYEBYk7HIwupXc" +
            "wkgXArBsQ/2Kr8XnLvxIPn/5UOISQHalSX30M2RQuTwiRkfPagD449++9JSF8+q817fjasXTN1s9qtoYxGIzi7CVQRBkQVEaHHfC" +
            "xAlYo2BZwLDQyoPiyF6g1XyG94IZBOQEUcn8+o2nU5ztORV6XV+/NpfQs81eVW1k0QwyaLaGYMN+UJSGjT1Y44KNMMpzZdxqsxF9" +
            "HIqck2O03Ip/eeVbJxuyY//VGV9XG4NqqTmERpBBFA6AwjQ47oLVrpZut7ItnHjrBVpVK37gZTFGJZNniGIxJ7+z7fUDthH+NtNL" +
            "KuksaekuwjhVRKoKOHWwU9OJ7oSSYe13b71Az6JYlMizeFDyhyqwgnweAsgDuybdKOWdq3L6iasV37SCfhmE/XCifpMUQ9I2kpcf" +
            "dfH5LZOnPrnreDkO7JXhK1QYPR3UY+dA3YahdJoEVWcra2wTNYpEJdLOjX2nxx8JrgwP02qSr5oAAJTGSmZkIq+O7zx+carRPJ7o" +
            "JtEUiyZQVcNdLdHAjWPv7PviuyMTE6o0Nraqv6G2CADArl2wzEyBjV6ZWVqqNJ1Axm5dNcIbc3PZ934CZjpbLq9pPlg9ijkJAMNv" +
            "fu/Ylj8f5M0TL/On//DysbuftYP2x6ncNgaDqi1xst6q6zBa0A2rTwIg5Lbdp+PfH23NBXdDgDDwxnc/ABizXzmxaa26r2mgRB7C" +
            "gqGFPKyFOmxvra2Rw/8W/wE+JyoYjJEEuAAAAABJRU5ErkJggg==",
        "netflix": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAD3UlEQVR4nLWXS29bVRSFv3WuHdfOw0lKqaAJlaBUogMmVUFijsQE" +
            "gYTaGeMO+BHwF5j2J7QgVUxARQwZoM6QAPGQKqVJeYW0cWM7sX33YnDt2g5KbKdlj+zro32+s/a6+2yLQ2GQwLc5vfhaxRsr0vIB" +
            "WCBDbxmVduHG2v72dUO6Adl16N6eW/q4TvqkgbtA2eASKMeNRqe0/iE7jUHu0f3SYYBBfIO14zj8e9YC7Hj3HvVlQVw+KsGUcSTA" +
            "BeAfTAdQ/5lAHRwLSi9k5fSOQR3WSv8LwJtA2+aRTcZQN0EksFK6JvBdTsXTABxLL+BvB6vKnjwzZC0sxNv3q6tr6+3ftp4G4EgF" +
            "fgVKgoc27ZGFAvUgX0ILDt6nL44sHZHqZAAAGdAF/oqgxLh9o9j06s1iGSetw7EAplDhT5ucMTOmFkaJt66U668DHBDJR2Z6CoAK" +
            "8MhBg/5R+wwBeV0qZSl9AGiflE6iwkSARCHvg8hJjJVBBzYhXQW8l7vbm5RwVoBBVAUPwnQZL0MbPE+66LnVSzvke70T1GAiQACn" +
            "JBoOtu0xMwryeeRmSlcfB9FmdoKpFMgASWz8twypiXWA31uSz+3axFCkqWJiGx1sNi/YCtPOGFUhdTCn4OJLqVT5I8xqUjr8yh4X" +
            "xyowepSaoIn5/VBPyIGA+fNZdqllc+DZfDhxsfqblREZcC/GRU4UzWpdclViz56pBlPRug+yKLEZwV7YIz2BHrCYpPWUaNgzWXEm" +
            "uWqCFnDfVplh+1Wf8uWU6Np0PFTumQJURFSBjTx+SNAcqCCKMryYEgsSTYZGmAQxNYCBDMVpic3IvxL8PFecPaAwYxVYSxl7MQSb" +
            "FLM61ksSj+WtEvqihjwAUP/DeSUC05s+5/QhoCKxAGkx4mYLy/07ShRmPJPEkkTb072Ps94dlASLZAvq7PzUJH6pFtNyQFGmOeCc" +
            "MtpTvgozAZiiCy7IZUDJulWR8GAqovDCuSw9KckkH8wMkAFziQCcR+/zht3LGM6tOVAHliX2mVyGmUuQgCrF7HG3u/u9w9/WEKNl" +
            "yICzSkxzPc8MAMMb7BrkIT4bTTIw49kkSoj8/wCw/GQkUOJ2A++VIBt4IYB5xIpED3j1WQMM4lMuzK23dzZl7tSQxfiBn1fCE8ow" +
            "EcDFH9OgSJ4bev3vXGE/AYqIW71iULX763KIuuQK4rtj8k8aSFIZFCjr2zxbROzaNYAlNnPA3S5fNlM8PJuylVb/yD2ghDkj6euT" +
            "Atja7cCWFQ+6aNuO7cdoTyndAfixL/krPNzd0MpHzfDlpqKWzGqI50qwVictv3HMHv8CS+agE6+l7IoAAAAASUVORK5CYII=",
        "youtube": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADZElEQVR4nOXXP4hcVRQG8N+9783+S1yTyIohYgqx2VgEI0ZBWBAU" +
            "rSTg1oKFTfoUWlsEEUIaITaCoMWiNtGANhEsDBpMikTFxohB0GiWDbsxmXnvWtw3cXYyk31DrPSDy87dueec755z7jln+L8j3OnL" +
            "tMX3ExhJWxLIxpZj3q1AfSfBSdBcJLLc/Gfllu7QHIiBeoxwwWLBfMFGpBfYHm8/WSZWE7M1ncRaxcUqUI3RGwN1SIRASg50CC+Q" +
            "Hsdu0i7CTtyLOdI2TKFE53aVIZF6hBvoYQPrWCP9SbiKXwnfkE4FZ7sDHjj4CL2Pifs2hz2N+dwGYcznhPoC5aHgzI8hWdzO7BnK" +
            "RbrVwKlGKoQRWtqgYZzSwL7R0SnoXWDhQMnMi8RFehWhmNDInRA2/dmEXkXYx5VDkfhkZjeBi4sROTgxuZBIT0Xqh8bQHINEtZ4j" +
            "E++KSCDtjXig2bcgUbFrF88tkdaprxOLdqKjsTtiYbAmjOcbUNMpOXmcU2/z6F7qK6SaopjEj/06tBAJO9rHP1BV3Ojy/BJff8jR" +
            "19lWUK2SJglLQtgRMfeP9jYcQl5Vzcw0R17h/Ee8/BLWqdfaqOofmIuYbkl5M4pIXWciDz/Iu2/w1fs5P0KvbV5M3917CiHfpWra" +
            "yMH9PPMEcWRbGYlSbhaTF6CUsuGyEf3kNEfe5OIPuYWkVnlVlfk9hXmbSuVWYlW+fVlw/nteO8anpzFFvI96ZAPcRD/bSuslrmUC" +
            "E1TC+W38scrRdzj2Ht1uVhG0Md4gIF0rsYo97YRSfmbHP+CtE/x8GfMUs9krk48vqyF57DOKZ3NK2zopgxw1UxQz+caTG67zTarP" +
            "S8IvcjNqNwImxHuaJGzr7pFaEuFSSfpO7k7txev2z2wMQi6b6Vyks0K90cwCXXk2TCPWpBilo842QiRtkE7G4MxPpMP5QNHJsenX" +
            "W4PLkKLhNUx2QLavL8ZsQyIdDr69FPrTaXLgabyK/aQ98uDZrDDU6kaFa9hJCanKN+6vcBnncCI4+2VjO2dDvz8mSyW/z2Sm0zvp" +
            "ztOZkyfjqUwoTTfEBqym683+JuEmNuhu0FnjxlWqLgt/BV/0hm02fJeL1OYZ3iUSMVm+Vfpv82Ua6+vlobO/De3vH4rBysiZ/t/6" +
            "tfXfwd8JfjO930CmTgAAAABJRU5ErkJggg==",
        "disney": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAIKUlEQVR4nK2Xa4xV1RXHf2vvfc49d+bODAMMAzowMqCCKA9LAirQ" +
            "DtjGSlI1NvZDa2yqNfhom7Qf/NA0adKaRhu1qFSJSqv9YorG2FRjwYJpakzUgsgwvBSkVao8lbnzuPecvVc/nHNnxjGVmHYnN/ec" +
            "s/fZ67/+a62z/luYuUg5yxARRGT0ujEUCGIai/LfFxxOzvKS6lnx/U/D6dlQq6Lk3gJ8cR/PAmAibRMNfJ7/+n9A48RMADARkDWf" +
            "NjouJAJoUDAGjMnvJ4Rs4n4T591nXBY+320ZWyAI2gComm/+BRPxMzkg5tMehxA+85IxFhEhhIDBFDYFYwwhhDEvi/z5XABnqwKh" +
            "oFEVsRafZoTqAIQASYIaB0HBZ/haDeIYmppwzhJU8xCp8t+odWrdmLHGvGpBKcQ4StYxNDKCHx5hcmsrFyxeynk9PcyY3klHxyRE" +
            "Uv59fICB6hB9e/vp393H4JkzmKZmXFwiZL7YNoB6BMWMhnHB5Trmq2KCjMUTKGGoDQ8zo7OTNb29TJ42jePHj7Onbw/Hjr6PaIYV" +
            "xU2azEXzL2b+wgXM7p7Nzv4+nn/2Txz/4BhRawXNPAGPhgxBR50UFq7U8VVughZo8wUu86z48leYM3cur23fzsFD71IfqEIUQSnG" +
            "iBICoAGqg2Adkzqmsfb6a+jtXcXmzS/ylz+/QNJSIavXQIQQsoINRVi0UhEQMWgIGDGoD6ABo3D12rUMnjnDK69sJwyP4NrbsSLU" +
            "63WMBiBgrcMHxRThzFKPDg4x9Zxzufvee+nb/TYPrX+YpFwmCxkhBEKWgQgii1epNSZH5gOiShw5Qj3j3O5u4sixb+dOmton44PH" +
            "A9YY0nodG0dkWQ0NRfWowQCIwVlLbSRF6ikbH9/A62/t4vENjxFXKvg0Gy1ZiZeu1vrwMMY6Ss7hM099pAZZSlQuk4kQOYsag2QZ" +
            "9TRFjCFOEoL3ZCagjVJVgxEDCBLAWIfWa8QhsOnpp7jv/g28sWMnVgyKIaQpEi9cpbN7erjm2mtJrKO9rcLgcJW+vgNs2/oyx06e" +
            "IGltRVGyWo0L513AJ6c/4ejRo5Say9S0hlIYVZPHVQWjgAqlyDL4yccsvewybrvjDm5d90Occ6RpBmKQ0qWrdc755xMjHDl4kKYk" +
            "YdqMGVx19VUsXLKQv7/6KhsfeQwbO25ddzurrljKkfeP8chvH+G9I4fRxBHIjarmSWwweekHiKxgnWXw4zOs3/AAz7+wlW1bthFV" +
            "KoQsw/jmFvYePsJbB9+hVm7i6NAISUcHv3r4Ydatu41zujp4dON6yt7zzau/xq4d/ezfd4BTp0/jgxK5EomJ0VqGcxFiI7K0jlqD" +
            "OkNdIfUQNbfw6KNPcuLEKVw5RpzitY7BCi4pkTQ1URsawopw/bVruXz5MrIQ+Omtd3Kgfy8PPHQ/99/zaw7u3sVLzz3LOTM6uOji" +
            "+biREUre8/UrV1NK60wtR8yb28OUUkxbpQmj5JSfOElSirjhurVkp09THx7CxQ4xvd9Qq4oLwrJFi1i6eAlLFl9MtVrFGcuhw+/w" +
            "wH2/4b577mbH6ztI4hILFs5jJBuhv/8gzljKSczUjmn84803uf3732XfoX9y6N33GMnqXLJkKS+8tI2PP/qQRYsuoXfNKjY//yK7" +
            "9/azp78fgxOCEaLE0dE5jad+9wR79uzlqU1PctePf4KJmgji+NfRE1y6bDld53UzUB3CEZFYy4L5F7LiihV0Tp3Csi8t4aPjp9i+" +
            "dSuzpk/hqyuWc2j/ftpam+numc3s2bOwNmJOzywqLc04ZzGSlCCJqdZT9h1+l+VXrqG5rY2ktYURYOMTm/jWTTfSOr2TLa/+jVpk" +
            "2Hv4PZK2FpatXEktrfHg+gdJWlupY+g6dzo9c+fQNbOLnlkzmdI1g5e3becPm37P05uf48Dhd/jlXT/jjZ27II4Rue47KgqRV/xA" +
            "lamVCjfdfAsaUoaHRmiuVDhTHWDzM5vxPqO9rY1qdYCL5s2n/+3dlJIyp0+eIqsNM3NmF2t6V/LXLVu4+xc/55k/PsuW13YwOJxi" +
            "gfO6u4nLCfv270MjR0pAzA03KyFg0oADyOo0t7ZSrw3jswxJUwYHh5ByCVsqkWUZRhxhoEqpuUK9npHEERo86lNqxz5k8WXLuOV7" +
            "N3Ln7T/CtXbgohJkGb5eJ/WeuKVCmtXAOZziUDy2nJCmKcZaTg4PY6xBohgDxB1TUGNIfZZ/AVMwnS1kqcfFQs0HjPW4pIztUErt" +
            "k9n/wUfYSe2YUpngFROXsHEJa/M+QtKEEhC+/YO8/XkPYjBaCAdVEFAJSFACAYLmTSvz+VkBIfiirxd9Hs0bWeQcPqtD/hSMjKkr" +
            "a1DyXuAkinJZ6HJloyEgWsgsVVQMwRQd2xTzkc03CiCmABsEzb/woIEUxbgYxY81e2MJDQFWNEAnzhZHnACG3LiOk+dGkUId5d/5" +
            "HIw0JIwqEhRFkZC3ZwBLyIkslJYKo0ww7t9JHOcTxcZ4T8jtoija8LAAoKEhOBl9L2hjTSjiqng1CMUchTjNBWZhXMCA80k8uqEA" +
            "+NyDUABAfB7XcYalkGyioKHImeDztpwfForrhqIep/oa1BZy3lFJctY0l9OCFDlYJJT3o/qtwQKF0tXG3qoQLISsMDeWjLm349Rw" +
            "gwUREHCmUkFV0cJQ3kZzjwgBo6GIu+ZAQxFbDbmKVoNqQNVDcMXzxtnAF1J3HAPG5KAaAEqtzagPBO/zMgmaX3sPXrHejyahaD4n" +
            "Da8LvR9CQBpqOmSgUiSoaVA0CkDsGAAF/gNJJj3sWEKQfgAAAABJRU5ErkJggg==",
        "prime": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAE7UlEQVR4nO3XbWydZRkH8N9zTs9LX9ZBW6Qwt3QDplvi3HS8jkWQ" +
            "ofKii0qULGqNQLIPmJh9wBn5oH4xMSFqmPLBlxgMQSMOAwuIITBgE5bpJHTTjq5jpRvdurVrt7Xn/Tx+uE/p0p26zg8SjXdyznO/" +
            "Ptf/uq7/dV33E6U2x7H3sCXeS+H/B/BvA4iQjP5DAGbKiSKKVfI5qnFYj87aG804ez6cswKo1mKjVA3PeEp4gRWX8YP1tKYpxZRr" +
            "eyu1fiKaBlqpjS8YQCaiUqYtS7lCMiaq0pSkPcslLaQiojKtKSoVUsJ6oUyxyKWNZBIUSgFQvdYwc2JKy4fWs/xylraztYddb/HA" +
            "rZwuMnySY3m++FG6V9GYYWgsqLPsUm7ewp3LuO86jk1y3xMcPE5Datqys1oggipL2hgp0P0Yn1/B9V0sms89j/Pim1y9gLZm2pv4" +
            "3jPcfCVbXuGdcb61lq+v5Q9/o6OR79xCZRYr1HdBzW+732F7P8UKlzSy/zh9gwxPMFkK2vSdoOcIh8fY9zb9I7S1ECVobea1g7w6" +
            "gDTV6lwBJBjL0/0hnujmVJ79I1zZQSLFvAxtTeF52TxaMnS20pRmcRsHxug/QTbN4g4m8ijXJ+M5HIhrf61Z+k7y5ggP7wxaHxyl" +
            "GvHXozz0EvtPBA0HzvDAUwzleGQHe4/xox18ex3PHeC3+2hIn+t/iGYWoyiimOcn6/nHabY8ifYA6nPL+ftxeodRZFEHyQRvnQpj" +
            "WRSCWlGCeCL0G7KzR8E5LohjUhk2/ZFHXqaxM2zKNLDpY1zRVjNnha9dy682IB/OZGOkSKeIK7S0BgAXlAcSEaUi1yzg8Q2Uyjz8" +
            "aT6zPBBuJMe91/PyJm5dznieznk8ejcvbmRNF5UiP/wsf76fr1wdwnrOFoAoyaFx1lwRXvjJDxIVuGERK9/P5nVs3cfoJLkSD97G" +
            "govYdpBHv8A3buITS/jm02xZz+qFITHVqx/nAKjGpBoYHOEvg9x/AwNj7BzkTIn3ZWhO8vOdPLMvkLVrPvMzdDWy523WXcWeIzz7" +
            "KhMlVnTiQvJAMkKZ7Qe468McOsHR0yy+mKOTnCrw3U/RvZpylb7RkGgOjTJ8hm1vcGMXG28nm2T3YaI6WZA6YThlhUSGbb2sWshj" +
            "PVTw69fZNcCDOb56Dc/1c3yM371O6x2sXcqPd/BCLwsv5u6PcO9Weo6SzswxDAm5IFGrCUpETTQkKOWDJnFVQBSbDrmS6dqbCOc0" +
            "oEiqpba3TqtrgSiiWmbDSvYM0XsYzbQ0U6mGd8W1dD2lVVQLt2qV6y7nS6tY2slv9vLTHWRmcUF9Dggl+GSB33+ZjTcGX58ZJ5cj" +
            "Xw7jUq3el6phbnKS/Fg4u3+Y3Ue44wPBCrPdTOpaoBKTyfDsXooxv7iLTR/nyR7+1MsbQ0wUpi8r2YiWLCuXcNsy1izml7u4qpGf" +
            "vRZcNFsuqsuBd82ToJDjomY238Q919LREtbGJhnNhX57YyhME6UQut9/nlcGQ9544QDpdHDZBQMg5PpCmThHqplblrB6QUjJ87Pk" +
            "ygyO0zfM9gH6h5AMqblUDOz/VxLOC4BAykREqUKloBYmZ22Ia79UIBu1UI7qE+/sVpcDM1scB14kI1JNwZ/VuHZRrQGcmjtb4PmE" +
            "zxnAu0CEMJw5N1uMz6X9d34Z/U8B+CcK2+V3fIEAXAAAAABJRU5ErkJggg==",
        "hbomax": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEZUlEQVR4nMVXu0szWxCfs2sCURAEzaMQH6ggKhYiBgVRSCHYKRoE" +
            "wcZCCxELu/wTQSy0sUgIFtr4LDRgcS94b2lj0MYXSFB8S9zN7vnd4ss5d9eNun6F38CB5Tzm95vZOTNniIg6iegvIuJEhB8avIDZ" +
            "SUT0T2HS/EECAuuQWRgp9LPCiUhhhQ/m9pSiKKQoCjHGiHMu5zjnxDknAN8hAeEBV8AAvgRQVZUASHJfSYlbcKGwsbGRIpEIBQIB" +
            "CgaDpGka3dzc0PHxMaXTaXp4eJBETNN0ReLDYGGMgTEGIkJfXx82NzeRy+XwkWSzWSwsLKCurg5EBEVR3ATk5+CMMcTjcRuQYRjQ" +
            "dR35fF4O0zTl+vX1NUZGRtySKA6uKApUVcXGxgYAwDRNGIYBzrkcpmnCNE1wzgEAnHPoui6JzM/PuyFRHJwxhkQiAQA2pVbA914R" +
            "86ZpIp/PAwBGR0dBRFBV1R2BkpISEBEmJiaKggu5uLhAOp3G4eEhHh4e5LyVBOcc9/f3qKmpkYZ9SkAEXHl5OS4vL6WbreCnp6eI" +
            "RCKoqKhAW1sbamtrEQqFEIvFbL8CgPTC0tLSZ15wWj8+Pi7dagU/Pj5GZWUlotEoMpkM3t7e8Pz8jHQ6jebmZoTDYWiaJq0X4/Hx" +
            "EYFAwGZkUQLCRalUCpxzaQHnHJqmoampCXNzc47/DwCvr6+orq5GLBYrSn5sbMxmpIOAYOb1enFyciKBhaL19XWEQiEYhiGHsFDT" +
            "NADA3t4eqqqq8PLyIs+LGIrFYiAieDweGwFHAfJ6vVRRUfF/liqk3v39ferv75epVlVVYowRY4w8Hg8BoHA4TKWlpZTJZORZxn6V" +
            "maqqKps+IQ4CjDFSVdVBIJ/P2wrQR+e8Xi/puu5Y93q97ggYhkGvr682xURELS0tdHJyQoqiOBSJSnh+fk7X19fU0NAgz4p92Wz2" +
            "F6DirPqO9HtwcOBILnd3dygrK0MqlZJrhmHIQAWAgYEBDA4O2vKAiKHp6enPg9C6KCJZKBdKVlZWQERYXV213YCXlxdMTk7C7/fj" +
            "6upK5g9BXtM0NDQ0fJSWndewtbUVuq7blAgSyWQSwWAQHR0diEajGBoaQn19Pdrb2223x3pmd3f3s5pgnxCblpeXbV6w3un7+3ss" +
            "Li5iZmYGs7Oz2NnZceyx5pGenh53mVAQUBQFfr8fl5eXNkvef78Xa60Q9z8ej39VEZ2TYnNXVxeen58dnhDW6boOXddtwWpNPltb" +
            "W7KsF0nBHxOwuqu7uxtXV1cSXDw+rLleRLvVO4lEAj6fz/aq+hYBK4n6+nokk8mi74D3cnZ2hqmpKYc3Pxpfvoqtj8twOEzDw8PU" +
            "29tLNTU15PP5iHNOT09PdHR0RNvb27S2tka3t7euX9GunuUie4k0zBij0tJSWRcMw6BcLleU9FfyrcZENCWGYTgVFWqBaZrfaU7w" +
            "W62ZqA82Td/riEhgKkT0bwHcXStTAHs/fge8gP3H2vO/iajzP5sJVx0noOivAAAAAElFTkSuQmCC",
        "hulu": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACFElEQVR4nO2Wv2sUQRTHP2/m9vb2khiNBkJE7JRIBAULW7VS0lhZ" +
            "WFrb+pfYWqSzEcE/wEoQLLSwCAiKFpoTQ8LFnPdz51ns3q136N3cuuGI+IW5YW/e3nz4vvdmTgBlhjKz3Pw/AEDJK0r6H5rNBVVO" +
            "/1dnJi8HpBoggR0YoJ0YbXYLARjvQLp6cvMu1VsXiPea2BMRjcev2b3/BERA/85APweiAJkLkXaczBW/0vGRXxfECj2XDVdc2fh3" +
            "wa8DwBowMgzjdOqU5PPSKcQO4j+sj4IVBiCgTpH5kOjmGmZ5PgEBtNGh8+YzvU+7yeaeDT4VgBhBf3So3DhPtLGOlO3Aco0VbbRp" +
            "v/zI3oNn9N7veEHkS4GAO2hnNgtIWhPRxjp2dZGv1x6ire5EiNx3gTlWwS5VsUtVzGKU5F3B1fYpXzrN3J3LaeD4LfI5YIT2iw+4" +
            "/dYApnzlTOKIFbTnCK+e5WDz1cSumApAnWIWyrSev+Pb7UdDa8tP71G5fg5Xb2IAOV5NXxoPMF0KNClEt11Pnq0kA3DbdSRNA5Cd" +
            "FxOULwUlM1xckn6XQ/neUoYre/T50AEK1BECUCZb7ROTB0BKBgltcvSGNrkJR2UNpDESWsSzKL2ujODiKvbUHNqNkcAS177T3apl" +
            "raYQrK1gVxaymJ0G3bdfigE4TPmdA0ay/3/9efS+94n5jWbuwBFqw38V4CdU/7sYTYiGCwAAAABJRU5ErkJggg==",
        "spotify": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAIA0lEQVR4nKVXW4xdVRn+vn+tfc5cOtPSK7XtTFtaKlcpbYMaX0CN" +
            "moDl1ogSLW21PghE5YHIA8MkhDcSDGpihaKpCgEhimADESMRCYXSmIJCB8LY0tILLaV05sw5Z+/1fz7sM6fT0kLVP9kPZ699/m+t" +
            "7//WfyFObYQGCA46ACzbuj57d3rzAtT5GVJLAS4A1QsBDh4xYNhp28i0ZcGi/u3PcrAAAGjAxn2cHORkptZ7QlOHru/tStVrzfxr" +
            "AC6G2XRGAi5g3K2x9JQEFekgzF4W+FDN8eihczYenejv4zcwYcf9O9ZdLfqPGLgcwYDcodwFqHQpthxLpWuSmRGZAcmhpBfluuvt" +
            "T/7yD6di4/gNCAShC/fe0v3+yOE7Ad3IYFH1QiAdkoE8OWvHnDhAQTJ2RMrVhPu9+QeV2/cu31Abxxj/2o4/OTR317qp7x059Fur" +
            "hu+jUFC98BZo+HhwAKCNf6t64ci9Yh3ZLXFSvql/ePUUEIIG2rhsnxzAkoNrJ40d1iZ2xJUazRMEA0+hk9M1QSCcXVlQrflYY8r0" +
            "b+0/8+5aC11Wgg8QEGqHijttHHycHckBpPYjefs58T3k0AlCKw8QVMuTdWdXV44cGiwXBgiBHBfGvDe+vRJIv2OSwQWQAhEYDYjW" +
            "4ooAhDbExHdJUOFAIYFwSGyFrMWyhEDBrIB0za6zH3gCGjACwKKhm3ob6ehfrRqWaqxwVoMhM6hWFID2wrBP4gGQ7xEakVkO9wCw" +
            "E9JkktPgOhPUTFiYah0BKhxqOuBeqp40SM6OzLyRv9Qztfuyf8362UgEgBy1a1ixpWqkxEoIKvxNJd9I2oughivTJh18c9q+UfCR" +
            "dLIw9w+v7sAophRRMwOw2EebKwR+jsRSdmVdSIIahQOk6rksCytGDtevArCJ5766qjISu55gR/ZF1XKHMVnFLv/3wo1P/z/am7tr" +
            "VafGJl0YgKvgWsXOuFCNBCQldmdBtXzzjNHKyjhS7T4fhZapmdqSYWGVMjRfrnpzxqy8M/YF2hzP0wwE6zaoIsE9oYbIwwYeMGJ3" +
            "o9Hc8865mw4BwO6+R8YAbAGw5RNv3PDTrJnWQ/gBiC41CghafqgnP5d9r6/5HgJ/glaGYxbMk++E8Y9wnw/YpwjNYrQKggHh2L2U" +
            "q8x4TZfAI6T2AHwFwZ8PFp8dXnj/KxOTzryhtT+2zG5WvUgwBhjXR4lLLRDKJZCmwsHAfuvKbmRmUDPBGwleeIN5qoEcE5nkykB2" +
            "QOqxzAIrYQoDp0A4T810XWoW7/btWP037uD9O98ZfhqXPlvAvQc0CHKrhKCmX8z+HWueQbTL1Cy8lcXKouEaUeBzJLY57DWGuDMv" +
            "0qGOQrWYWWp6PUuwnsAwk1F9SjpPyS4Cdb5lYSaiARC8lueE/UmmHK4raRbhKsWe+1MRVC9cZWEZ59ZIWbj17cVzf/5RpfREWzR0" +
            "U3Us1JYgLy5DYdfS9VnriBnIlSSgsaKsopJBgqjeKJykJAoSdBgc9Plvre3Pm35WtNDv7rMoTRYVjRxz2fuK6R1X2JnFNPzmgnv3" +
            "AdgOYPvsPes3hJHiq9b0H0JaASEBCCdCcd6ONX+2aJ8/LgSBgGu/hG2kFkLsYyV0MrNjtV+lCFUvoKQjJHaL/AfFp0JWe3r4rIf2" +
            "A0Dfzm+cgVplM6vhEjVSuQnJWY1WhgAcHnfYpiIJjDbLurOvwFD2AfWEVMtzAg0BiUAQVLUYM+sKkxE4GUnn+Wh+fZF3vjZvxw2b" +
            "rKIHQlEdy9VIH6qjBoB6K4LcpqKtgfY2lLv8g8brEF5m4BDAtxhtnzN84EUzDyFEwnpV+BzVmksALlXSMquEWVYN5yhPd/mYf93Z" +
            "LGi2VPWE8vQoC03ugGFbNOgFT36QGaejkAA5O6J5M73RyOqXHmhR2bat67P+aQjT58f0MjfkE5f6h7873/N8JY82rme0FdYdL0By" +
            "qDExgwvIjCp0IENlS5mKs0mPsxq+pLEiASCCGZIfkOlWkU26XUz4QpEzCfXIEWksBIwQ2gPhn4j2HEP6+84Fv6rP3rO+Kxsp1gm6" +
            "jeQMpMS2voDEriz4WPHkzJHsKgJA/47VNyjEB5C3hKiWEFtxYyUAJKAJpRitYBGAC6p7EvUqjA91dtfvG5rz4MG+19c8zs54hWr5" +
            "xBvgjMYkfHP32Rt/0y7HzXT0L6zGZarnDtKOk6XkID/U0R5jVQRprAQgGLyRb4djO4TLGTml1SOwLMfRvJleOGPytC9sn3336LGG" +
            "ZGjdFaQ/iqQAbzcT/6XJIYDVaIiE6qlMPONrRoAsksUr9yz6xWZowAwYFDRgby++/wm432td0UCedvY73mggTY3CVSsSkiawRlln" +
            "NCXds2fxfZtbB5eVV29QANDonX671/PH2J0FAOlD/d1p72O8My57YAjJurPgY8XDRW9lEC62MHWs+GCA+2ffPcoM63y0+Ri7sgAr" +
            "4/a/sYFSOwaW4M2HK9N6vrN3zoYa7hhozwYnHUxmb13fFXvzQRI3M1pFY63BBJp4nU6Femww6YxU8gYS7mHF79i54Ff1EweTjxzN" +
            "WsK8jeSnEU8YzY7/f+t3azSrBCBPgOt5iXftWrLxSQDAwIBh8KNGs4lMlKua9tzanu5ZuBJJ1wFaTuNMZFZCjivcWre1cMi1H+BW" +
            "WniwUav/fv9Fvx7FAAx3QKc3nJ6CjVV6OLw09Mz5juYlgC6CuBDQZBBlOwYNw7AtpPDi8JK5r7b7iI8Zz/8DecCItBPteSQAAAAA" +
            "SUVORK5CYII=",
        "tiktok": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADgElEQVR4nO2Xa2hbZRjHfznn5NI2bdOmWTK0mc28xLR1dENQmeAF" +
            "tlnbKbjCivOCYkUcflAEFcQvQxEG9oOCePngZYKMCY4qbo6t2K0Kc5oNS/0w6SrtXNKmjdMsl3N5/NBY283EpKnWD3vgwHnPed7n" +
            "+Z33Pe/zf18bYAE2VsiUlUp8GeB/A6BV0lmtrcXX+wA1Xi82EZKfDzBzKopVZhwLkKVc6iq/3H7wiHyVSsvJnC5Dr78ntzoby4pR" +
            "8RQ4RWh3ObjBrrGxaxNdkY6y+i/LP2BJ/mZNgG0vPE2bN/DfAiy00H2d7H77TdZ2rAe7vaQ+Ff0DWw4cloRhysUWnZiUnR99LOHu" +
            "e8WBrVic5QOw0lkRy5qHMETkpw8+lUfcwYIxSl6GNqcLe3Mzmj+AZLOkoycQkUU+5rEoZ0d+xNt7NzU+LyoQclQR1KoKxv1nAEXB" +
            "fctGfD3bCa/fQMdqP6vPxTm14zH2pGKLXX/9nU927ebbD99h55Z7iLS2Uh09XVTqigLYNI3G+x/k+r4nePiaEF2eOvx2DTQnw/VB" +
            "9l2YYuEY2BSFjGmy5/gQXxwfpt3lIeRwM5o7vzSAus2dtD75FC9du5Y76t1/vTDNS4Z/HiL/tQlMBjMJBjOJYikKA2hNTQR2PERf" +
            "S3AuuWlhDn2HfuBrkuMTxGdnsJZhF1EQwNW+jnVtrXR66gAwPhti8vnXeGP8JAcz00yLTqrJU/FOpiCAsyXEjY0NNGgqZHWy+w7R" +
            "Px6lPzU+76Py99NQjhWshIrdzhVOx1zDMJhJJjmUmb7ISQVlQQjDoFymggB6PI5lmnON6irUtquxrMVC62wJUeP1ouWzWucSZAx9" +
            "eQBSIz8wFsuvcxv4+3rYvLUbXC6wO3CGI/gefZybVvmoVVXI6WS/H+WMfqEsAChUilVV7nz5VZlZUFrjs7Py4v4Bue3d92XTkWOy" +
            "6+ezMpXTRUTEPBqV05GtErG7yy3phbXA1RyUtw4PLhIZS0SmTEtiuiFG/pk5EZN0z7PyiicsSnHhKV+MrrwuLAP7B0R0Qy4xyxLz" +
            "xKiktz8ne30bJKA6yxY0GyUcTAL1DTzTvY3eu7oJtKxBVRTkl2myw1EmvzzK3jMj9P82RszMljf5+cQlnYwUIOKo4+Z6P1fZq5Gs" +
            "zlj6PN/kkowaKawl1oSSAf4tW/FzwWWAP8WoclVZov0BohAe2P33q3QAAAAASUVORK5CYII=",
        "crunchyroll": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAE2klEQVR4nNXXT4hdZxkG8N97zr13koIm0Vi7KFh1YZpKF61YKi2J" +
            "lZKsCgqji0wmlWoXKiLUBqGFm6tQDf7FUKkVbcZMFjJUpOqiWKuDlSKihSa0sbgwWJCKbW3TTDK595zXxZx7M3cyk39dqC983LO4" +
            "7/c+5/ne73new3854nITc0VukG8ezoWKdhW5TWtl8SGg3KaVXcWl7HlRDGRXoSeXv2VOWq+jDc7ox5xTY/9H9NRvGkB2FcONctr1" +
            "uEO4WXo/NkiEV4Wj0h+kR+OQ51fmXhaA4QZN4a50hwktNeome7iGxC86gcNqD8asoxcCsSaAUfHdPq3wgLbNFtVCaikbEG/gZekk" +
            "rsA7dazXwYJ/qeyNWY+cD8SqAEbFp+w1Yb8Ban0dbX0VfqY2o/Bnx70U8wa5TcvVrhJuUfq4wke1sOCeOOxbOamMOdUFASyj/VPa" +
            "fmCgklJLS+VX0hfjx56F3GOLynV4i/C69ELMOgp5pw/hyyZ8xIK74pAfrcZErCyuJ33StSq/EzZKtUJLeiBm3NcUvgd3StcqlcLS" +
            "/agl/q7yuZj18+wqHPcQ9hi4cbWeaK1CSWblCzreZlFfW1vlqzHjvtzlfUoPadmuRoWBFGoplArpu9J8btPSUwV3526bFL6BnfZJ" +
            "vbP1RqIxon6PLdilr9LWNvCka9yfe2zR8riO7foqAzVSCCl1FCqzMeObcdjr5lW6DcOF3dKGnHJThMxJ5TkA/LZ5rk3quEJioC98" +
            "1j+skw5qeZdFA5RCMTrCUDaAvpddRU4qg4yeOieVMeM0vq60YyXjZwHMjzr0ZrXUVkq/iBnHLNql5SZ9lTjn2JZYqJxRejF6aluX" +
            "+cKcOgnpcWmQXZ2YUw3lvFjaQQSZk9YL1zW3ndJPclIp3S3XNJulIyh0VK7OrsJzZ5s7SF1lzDopHfOiTcuTx99mSds3gr4F6TfW" +
            "eS9uVI3p3cqotZUWfSZ6nh6aliulrTJ6Bg2avzq95BlDXznnFiAVqL3mtH+bcKuWaLp9LeUs9KW2qZx2NHr2c/aq5ZTbhS02eNiz" +
            "42I0DuCMvnVeFTZIr8ScMznlrU3ZJdtZPaLhIZW+ltM+jCcacfqg0rTKT+OAA9lVmF8BIMgkYs6pnPacwjXYmDtNKJxoTv/C1p0N" +
            "Ux07sGNkWAUq/1ydumFsG93Np5vfza60Gc+rRvRfeOoJoa8aaUVfv1GM47C8QccBbG/OLD1q0aKOjnSbd/sLjikbsb24KJsVCi0D" +
            "JxV+DWNXdDmA6KkzRTNMPKYtpKnoGQgHz9OA54tUCun3FhxJQm8NAGDfSDq/4pSXddyWu9xgwvf1/U1LybmWukbpujn7BaX7Y25J" +
            "mlcOr2MAoqfOriIOOqJyr7aWlu/Ew17DbrU3lEppYO1+WBLxQmgrVPbGQX9cayg5R1hG+j3rESfda51bc48fxiFPSbdLL+loNSY0" +
            "9MSllWohtLUwsOjzMevBS56IGHPHuxQOGHjCZp/wignsw7TSptFMOGzRyiJ+KX07DnnqsmfCMRDTrhe+JL0H+53ymPWukm7BB7AJ" +
            "J4Uj0p/ikGeW55+vxqWN5bvcoPSxpgeewQvDEXwshzCpWG0GvGQAQxCc/dDInSa83TsUTjnthK0GI4FZMp+L1YtLi5HL/S/Eat+H" +
            "/5fxH9KDHbwwRuqIAAAAAElFTkSuQmCC",
        "bahamut": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAIZUlEQVR4nJ2XXY8dx3GGn6rumTlzPvYsz3JXIiVaoAnYFozEyMeF" +
            "IQS5C3KXf+M73+TP5C/EcBAEuQhsGTYMC7YSGLZiSibFJXeXu2f3zJmZ7q7KxSwpCogsJAU0MMBU4a2vmX5fuXn5kfOVJohGTEZU" +
            "Nqjcg5ARmd66/4nQrzBVRRByziAQ/7S7U3zA3HAdEe0Q6v8z6JdMABUURUS/LoHJH6+mJxmYctb/N352BzNKKSCFOEH47Xn1/Apa" +
            "EJmh3hBoUQ18VddFZIr8mrEUM8yNYRhxN6LJEcozJIwkO0DcwANBW0JoKd4Sq4DKVHVAyG6QDfYjBEVCgKhoCIQQKLmACMaXkxGg" +
            "oeE6J1IpSIYY6pYytqjXaDhAS41IIGiDSkWoBUTAnVLKFBiUPCTspiOGiKhQcFChqRtcHK1rYlDyG9NyhIwzeCJJoW4CUWOLpw0i" +
            "guocoZqqFcUcLA2oCnK7+hp0qrIUQjaCGyYg7jjQ70ekisyqCq0ilMybKRTLFEuYF9yFiAequEIkkkRxGZAwuZsV0AoTwczxkogx" +
            "QikwJiqUxJSARcHFaUbFRBisQBmJrxZWBNyogXmIDO6oGVEcJEQsZwKORfDb2YkGpBgeDPU5yIgWo+RCcsPqGTqOVGRKrjHdMcaG" +
            "WEViFUkixAwZQ2LAHEScZV1TRSXhxF4dyU4daqae+xuro5SQUNvh3sD8AHWwfY/EgBQnLWaU7NQWqP2QnZ3jagRRokEXC5VGcGja" +
            "GZgzpJF53WC5IHl/4SIBCTVCALE3R0ZOCrURukJ++guGcceQBgCqMEOvLslSY6st+/Etju5/D33rAKtmDNZTDYVmXxjOLunHgfrO" +
            "huZoTRanSo6kbvQbh/989oJehVDp6xE0IXAQCk+l4fjyj2z+/Yes7mzIVUt1eEK9POLys4+Yectw9RMuPtlw/Lf/iJsTz29od4nw" +
            "8G2ufvsY3/XktuGPh5G/+Ie/Y6iEyiCaO48vz/mXs5cMdeYBa15Iz1AShyGybYR//uQ53w89P/jme4TqGxgjrFbY8jvUd59Sr/4a" +
            "LQ/ZPBnpPvyU9dsrUhO5WLRURxX1OxvyvGK+3ZN//1s6CnWcE/ueGKJQNRXtck4bM3+2POTx9ZbtMLCuA2/P1jzbBI6un0JWbFaD" +
            "NnhoGZMzCw8IrKj2hYvuCv2r+1ijzLJT5cLlrx8TqooQleHZS8KzK7i8QWdzkmWUAruhp7veMTdhXy5BoEuZax24F0b+5r1DvnfS" +
            "cPWHj6kdam+pSkPjwijCPp2x/e+fMn8UWRcY9jfs15GmrXjnnXvM7x+zu+mIj95l4YHd85fTndTUqKriIsRYEczxOmDU1M0h533i" +
            "ly8u+fknnzJWNbOTd7A60VtH73sGvSGlkayZ6njDzaoiPDwmLhuqbqB7csrZ/pqrZ+fk//qMZVPTi7Eb9sSglJSIo+5Aag4PIysi" +
            "w+jQ9nwjtPxugBsTXBp8GAndNVxdsVnN6YeeHjj0FwyD01sk/OYXnP3+Ies/f0BThE6F5s4Bi5OWl8dLvB+opWF/9jk9HWqKmihS" +
            "wAan8cjKG2ajcOMZXJmlTFlC3xr91ZZcvcV2XJP8LtX8Aef7ljA7RiWStAcRDpo5vRfkZI2f7xgfn9Lsna6tmR8fMjw9pc83lDCi" +
            "IhEPgdPtNS/2e2TWIFrxSXfFMBjz/QMWfUsz7im2pYSRsQ7kGEj9FgsRVRjLJc/1OYsP3me3iAwRYp/xzQr91rv0JdNdbpmtl8SL" +
            "K9z39LEjuoGLsPfChScu9juCBvZp4FgDF4enjFfXtPN7zB79PYu2IjctIURIHQfrQ8Yuc3TybU7vF7r/+A3NvTusTu5wffmS/NGn" +
            "2AffZVbPabXi9KAjPhkZ+w5rIrEpznpZ8f7RBmSBe6QLzp2DNbkf0XrPw80Rl7bl4yefYU9/htIi1TXikayG07Lsl6RBqL57RGkP" +
            "sIsb6m+/ix4fUxvsbq7pDlrm779P/vw55fSc6tGGiEXGsefjx7/jRSqUBIbTSODd+SEn8xlWXfNvnz7hm4sP+P5fLrBySNCaJtxn" +
            "qOdYyFRd5sGmZfG4x3/0S86OI+v1kvTjD8lubPNAPmgJb5+wtXM28T3uWkCuut5Nlc/PL+n6xM56UkqsY0PVF85XGS8JtxVHuuU7" +
            "R9eMREJ1SRUWBBZotUZ3C9LBCd1Pf8XpP/0r2/cOWT96QLq8oFouqA+XyHqONTV2d2CxWTHrZsiwu3ENkahCFmc3Clepx4Mwq2us" +
            "21F7izTQ2Ye8tTMSS0RuEJ8jAolELEp/0CJpwZgCra3pV3MOZg3BwRUyDsm4Sp/REkh6F7m5vvYQI44jIuQxc5UH9l6IQZAEzpLg" +
            "f2ApZ0QpIIpqnJhTuSWyYhTLOAVp7+J2lzrcpVgmRgUEKwURIaURc6OatUSNEzOfSKegQYmuVMUIxQhNjZpTm9F6Q/Zx+o1OnOn2" +
            "CDhEUUwHUspobBEqYnQMw81u3Zx6NptIa85EFcH9lcpxgihNrAguqBtxNqPOhg8DbpnArSyyN+n7F6RTaFAOqOPitY8grzsMTKqI" +
            "SSVFc0OQSXfcutYSqCslOAxuhNLjNlIcROU19/cv408wvgIWBK0wenIp0z0TAmb2GviVRaNHCAgBR3GbMg0xICh1GsjjKeBkqVDt" +
            "b8udhEuwPCknybjsQTe01RLJhkZQ/wL4f7PoXvDbmTqOakAQSjEQBway79GwQ6MQh/YLvoZj8kpNCVAjYY6oUrzgVoDwleBTBzwB" +
            "hrsjKEjA3CcF7I5pQPQOIoox4B4RDCRPcRJBy1SCLREWmIJZxly+VkXGafnK62EWmz6V6SjKkhBa8GP2wxaXM0TSa3067c+rhWwo" +
            "Vk27oICHr9WK/wPjdniMVCiyewAAAABJRU5ErkJggg==",
        "abema": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAGeElEQVR4nK1XW0hUWxj+9mUmHScaB8d0JkqUpBtmgqKh5INSmZBa" +
            "D71FQTNSFuiDRRfwIaoXK8KXIErMIqEixITMsTIp7CpUVAxaXjI1waLwsmfv/Z2Hc/Y+Tjqi5/TBgpm9117/v/7/W9+/fgEAsUCI" +
            "oghBEKBp2kI/nQFhoQ4IggBywT6HhfhfjK9cuRK5ubnms7nmy7IMUZzbDOczRFEkACYlJXFoaIgkefz4cQKgJEkz5s/2LMyYnwOy" +
            "LBMAS0tLSZKqqlJRFKakpIQYFATB/O12u+n1erl8+XLz3f924PTp09R1nZOTkyTJZ8+emQtPN7B582b29PSQJLu6umi1Wv97BKYb" +
            "aG1tJUlqmkZVVUmStbW1XLJkCUVRZGxsLM+dO0cDqqry+/fvtNvt4aIwfwciIiLY19dHktR13XSEJAcGBtjW1mbyQ9d1BoNBkmRn" +
            "Z6fJod8dkOek5z8QRRG6riM5ORnx8fGzvvN4PPB4PAAATdMgSZI55927d9B1HZIkzdCOOc+HccSM45eXlwdZlqEoygwnSELTNJAM" +
            "MQ4Ab968CVnvd8wabmMYoXM4HOzt7eV8oOs6NU0z07R9+/a5jmZ4xttsNkqSRKvVyrt375Ikx8bGWFRUxAcPHjAYDDIYDJqENAxO" +
            "h6qqTE1NDdlMyAanh2Lx4sVwOp1QVRUHDhxAeXk5NE2Doijo7+8HAOi6Dk3TEB0dDVmWTaWTJMmsDxMTE/j8+TNIQhAEREZGzpXp" +
            "vz0TBIEbNmxgR0cHy8vLOTIywkePHrGpqYmNjY2Mi4vjyZMnzZ3duHGDZWVlPHz4MK9cucL6+noODAyQJM+fP0+r1cqxsTGS5P79" +
            "+wmAFotl9hQYeS8oKODz589Jku3t7ayqqmJJSQlPnTrFJ0+e0OVysbm5mWvWrCEAxsfH88WLF+zt7WVzczPXrl3L6upqjoyM8P79" +
            "+1QUhSR57dq1sCmAQYyysjL29PSwoqKCqampLCoq4okTJ9jS0sLY2Fg+ffqU2dnZIeTcunVrSL5LSkoIgOXl5Wb+SfLly5dhdQAG" +
            "O1+9esXs7GyWlZXx06dPIYTy+Xw8evQoq6urKUkSbTabSdTCwkJevnyZx44dY0REhBnm27dvm2L0/v17U4pnCJEhJENDQ3C5XMjK" +
            "ykJCQgKAvwWlv78fg4ODcLlciIuLg6ZpGB8fNwkUCARQWVmJ0dFRiKIIi8UCi8WCtrY2FBcXQ5ZlTE1NmYScAcPjqqoq1tTUMCUl" +
            "he3t7ayoqGBmZiatVisdDgc/fvzIdevWcffu3dy3bx+3bNnC2tpaU4aTk5NDdnbx4kX+/PmTXq+XWVlZ4aXeCEliYiJ7e3vp8/no" +
            "drsZGRnJS5cusaWlhbt27WJMTAzz8/PDik9XVxcLCgqYmJjIQ4cOcWJigpmZmdyxYwf9fj/Pnj1Lu91OQRB+T8O/ecnLy+PDhw+Z" +
            "l5fH69evm4v/+vWL8fHx/Pbtm/ksGAzyw4cPZnEyYJTplpYW5uTkhLyrrKwMETpTiIz8tLa2Ijc3F36/HyMjI2aahoaGYLPZoKoq" +
            "FEVBU1MTMjIykJ6ejtWrV6OkpATd3d2YmpqCIAgYHx+H1Wo15xsYHR2dQYGQS6kkSdB1HSRhsVhQWlqKqKgo3LlzB4FAAE6nE6Io" +
            "Ynh4eCaZAMTFxUFRFERHRwMAuru7kZOTg+LiYnR1daGurm7W7+as/0YhAcCdO3dy/fr1BMBVq1bx4MGDTEtLoyzLLCoqYlpaGvPz" +
            "88019uzZw6ioqLnvGtMjAPxbMm02G65evYrBwUFMTk4iEAigsLAQmqbhzJkzOHLkCAKBABobG7Fp0yakp6dj6dKlUFUVFy5cwMaN" +
            "G6FpGlasWIG9e/difHzcLNfTMet9gCTsdjuioqJQX1+PpKQkeDweKIoCp9OJhIQEWK1WaJqGL1++wO12o6amBh0dHbh58yYyMjLg" +
            "drvR0NAAu92OiIgIqKo6a/jD3ohUVcWyZcvg9Xpht9thsVjw48cPDA8PIyMjAyTx9etXAMCiRYvgcrngcDgwNTUFTdPgcDjg8/ng" +
            "8XjCGg8bASMVDQ0N8Hq9ePz4Me7duweXy4WYmBjU1dXB7/dj27ZtyMrKQmdnJ/r6+vD69Wu8ffsWPT098Pv98Pl8uHXr1v9rTKZX" +
            "MEmSQv7bbLbZK9ws34Yb8+4NjZph/Cb5R3rEBTWnvzemf6JRXXB3/KfxFwF1PCrO0P2GAAAAAElFTkSuQmCC",
        "bbc": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABOklEQVR4nO1VwaqDMBCc1eQgQYvX0lM/RfCrBT/Fk/RabBFLG90e" +
            "2gQree3z8F56SCA4bGbHYcluiJkZHlfk8+fBQDAQDHyFAWHAp3lERH/CI9+TUADANE3o+/5H10QEpRSiKML5fH7LS9N0lR4xMx8O" +
            "B5RlibZtQUQ20eDdboe6rrHZbLDf79H3vZOnlELTNOi6DkVRvNWrqgrb7fZRASLCMAw4nU5Ox8Mw2OTj8YjL5eLkXa9XMPOv9YBZ" +
            "FwghQESI4xhE9IKFsHcVUkoQ0aN8T57BUkqs1XvpgvlexpY8g13xNXrfMwdMmcxexly8eWz+XaNnDWitwcwYx9EeGqy1trHb7eYs" +
            "tzlbqyeMQJIkyLLM2TZJktjbnef52zac53zSA56T0PsgcrL+aYXHyPscCAaCgWDAu4E7BRIsOWFByT4AAAAASUVORK5CYII=",
        "muse": "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAMAAABEpIrGAAAAulBMVEX///8AVucAWOcAcfIAU+YAb/EAZugAYegAauwAc/QAUeYA" +
            "ZOgAXOcAZukAZe0Aff0ATuYAafEAd/uit/QxaelJeuvr8f11le8AQeVjjO7v9f3V4fqPqfLF1fgrdeq+zffi6fwASOZdj+3S3/oN" +
            "dfC1zvmuw/U/fuvi7PwUbep1pPRqkO51p/KQrvL1+/9ah+1imvMsifqvzf2QtfNIjPKXvvoAcfohh/1oovoxjft/tP4AZPTH3P1+" +
            "sv43XZbuAAABp0lEQVQ4jdVSYVPiMBDdJE2T0KYlUbCCp2BbhIocpTTiif//b92mrd6M3tzncz/t5L3Z995mAb5PXVxOpv/Cr7LR" +
            "+LrrZvO/4TcZIeTSdz+C4PYrfpcFhBIPTImIyJcZi2VAkOAl7mMdxvlnQjQi9IqQJ4Cc6DCMF97KfVF+GFiS5eqaBiuABxGGUqwB" +
            "doWRZtfj04wEExBxkMMdDTdSJzOAynBmhtyPIzpez4ggaygisdVSAswTzpib9QRCx0+QB4LCKtYyj3WBUpIxxgeJn9kEYEXFLWy0" +
            "aEuhazgkjCum3k362DexqMpYJ9Akeg+cmxNXhd9bfRjGCNHggAbdmaYxvDgbVeOGjE17wiaKHrRE/0dptpwlZenUEeDFpi/9Dwkt" +
            "EcdVFRzVeQ2ts3s4uNT1EvNYYuGAHedMMZPDm7PbnU3T516h9AQ/YGqYUnwPcLK2PdnUDf9yITwBcy8SpZTBXR9R3ab215C0ihBv" +
            "sEHzyvlXRLHq91XskSA7LSR0wTqC/bjClhraqS1e3evZN41LrT3/OYm2Gs6orIbXt+fT+vPh/L/1Gw5rJHSBfl6XAAAAAElFTkSu" +
            "QmCC",
    ]
}
