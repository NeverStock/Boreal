// SPDX-License-Identifier: GPL-3.0-only
import Foundation

// This code is linked only into the short-lived, unprivileged update process.
// Its delegate callbacks are serialized on the main queue of that process.
final class ReleaseNetwork:NSObject,URLSessionDataDelegate,@unchecked Sendable {
    private let image:BorealRelease?
    private let limit:Int
    private var bytes=Data()
    private var session:URLSession?
    private var redirected=false
    var progress:((Double)->Void)?
    var result:((Data?)->Void)?

    init(image:BorealRelease?=nil) {
        self.image=image
        limit=image?.size ?? BorealRelease.feedLimit
    }
    static func assetRedirect(_ url:URL)->Bool {
        url.scheme=="https" && url.host=="release-assets.githubusercontent.com" && url.port==nil &&
        url.user==nil && url.password==nil && url.fragment==nil &&
        url.path.hasPrefix("/github-production-release-asset/1505671826/")
    }
    func start() {
        guard session==nil else {return}
        let c=URLSessionConfiguration.ephemeral
        c.urlCache=nil
        c.urlCredentialStorage=nil
        c.httpCookieStorage=nil
        c.httpShouldSetCookies=false
        c.timeoutIntervalForRequest=20
        c.timeoutIntervalForResource=image==nil ? 30:240
        let s=URLSession(configuration:c,delegate:self,delegateQueue:.main)
        session=s
        var request=URLRequest(url:image?.image ?? BorealRelease.feed)
        request.setValue("Boreal",forHTTPHeaderField:"User-Agent")
        request.setValue(image==nil ? "application/vnd.github+json":"application/octet-stream",forHTTPHeaderField:"Accept")
        s.dataTask(with:request).resume()
    }
    func cancel() {
        result=nil
        progress=nil
        session?.invalidateAndCancel()
        session=nil
        bytes=Data()
    }
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,
                    newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void) {
        guard !redirected,let image,response.url==image.image,let to=request.url,Self.assetRedirect(to)
        else {completionHandler(nil);return}
        redirected=true
        completionHandler(request)
    }
    func urlSession(_ session:URLSession,dataTask:URLSessionDataTask,didReceive response:URLResponse,
                    completionHandler:@escaping (URLSession.ResponseDisposition)->Void) {
        guard (response as? HTTPURLResponse)?.statusCode==200,
              response.expectedContentLength<=Int64(limit),let url=response.url,
              redirected ? Self.assetRedirect(url) : url==(image?.image ?? BorealRelease.feed)
        else {completionHandler(.cancel);return}
        completionHandler(.allow)
    }
    func urlSession(_ session:URLSession,dataTask:URLSessionDataTask,didReceive data:Data) {
        guard session===self.session,data.count<=limit-bytes.count else {dataTask.cancel();return}
        bytes.append(data)
        if image != nil {progress?(Double(bytes.count)/Double(limit))}
    }
    func urlSession(_ session:URLSession,task:URLSessionTask,didCompleteWithError error:Error?) {
        guard session===self.session else {return}
        let callback=result
        let data=error == nil && !bytes.isEmpty ? bytes:nil
        cancel()
        callback?(data)
    }
}
