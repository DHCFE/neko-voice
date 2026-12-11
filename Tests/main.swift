import Foundation
let testInbox=Inbox(test:true)
try testInbox.start()
testInbox.report(mic:true,ax:false,busy:false)
func synthetic(_ frames:Int)->String{
    var samples=[Int16](repeating:0,count:frames)
    for i in 0..<frames {samples[i]=Int16((i*13)%30001-15000)}
    return testInbox.add(wave(samples.withUnsafeBytes {Data($0)}))!
}
let ids=[24000*16,702776,24000*120,24000*5,96001,6000,7200,96002,24123,12345].map(synthetic)
precondition(!testInbox.hasRoom)
precondition(testInbox.add(wave(Data(count:12000)))==nil)
precondition(ids.allSatisfy(testInbox.available))
print(ids.joined(separator:" "));fflush(stdout)
while let request=readLine() {
    let sizes:[Int]
    switch request {
    case "short": sizes=[66960,95760,100320,172560]
    case "long": sizes=[6000,24000*120,96001]
    default: exit(1)
    }
    print(sizes.map(synthetic).joined(separator:" "));fflush(stdout)
}
