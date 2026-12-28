interface Offer{
    name: string;
    pricePaise: number;
    stock: number;
    seller: string; 
}

export function cheapestOffer( arr: Offer[] ) : Offer | undefined{

    let res: Offer | undefined ;

    for (const offer of arr){
        if (offer.stock>0){
            if (res===undefined){
                res = offer;
            } else {
                if (res.pricePaise > offer.pricePaise){
                    res = offer;
                }
            }
        }
    }

    return res;
    
}

